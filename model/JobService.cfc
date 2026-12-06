/**
 * JobService.cfc
 *
 * Data access + validation for the "jobs" table.
 *
 * All values reach the database as typed bind parameters (the queryExecute
 * "params" argument is the script equivalent of <cfqueryparam>). SQL is never
 * built by concatenating user input.
 */
component accessors="false" {

	// Allowed values for jobs.status, in the order they appear in drop-downs.
	this.STATUSES = [ "wishlist", "applied", "interviewing", "offer", "rejected", "withdrawn" ];

	public JobService function init( required string datasource ) {
		variables.datasource = arguments.datasource;
		return this;
	}

	/**
	 * List jobs, newest first. Optionally filter by status and/or a text search
	 * (matches company, role title or location).
	 */
	public query function list( string status = "", string search = "" ) {
		var sql = "
			SELECT j.id, j.company, j.role_title, j.location, j.status,
			       j.date_applied, j.job_url, j.created_at, j.updated_at,
			       ( SELECT COUNT(*) FROM materials m WHERE m.job_id = j.id ) AS material_count,
			       ( SELECT COUNT(*) FROM keywords  k WHERE k.job_id = j.id ) AS keyword_count
			  FROM jobs j
			 WHERE 1 = 1";
		var params = {};

		if ( len( arguments.status ) && arrayFind( this.STATUSES, arguments.status ) ) {
			sql &= " AND j.status = :status";
			params.status = { value : arguments.status, cfsqltype : "cf_sql_varchar" };
		}
		if ( len( trim( arguments.search ) ) ) {
			// The "%" wildcards are part of the bound value, not of the SQL text.
			sql &= " AND ( LOWER(j.company) LIKE :q OR LOWER(j.role_title) LIKE :q OR LOWER(j.location) LIKE :q )";
			params.q = { value : "%" & lCase( trim( arguments.search ) ) & "%", cfsqltype : "cf_sql_varchar" };
		}

		sql &= " ORDER BY j.created_at DESC, j.id DESC";
		return queryExecute( sql, params, { datasource : variables.datasource } );
	}

	/** Fetch one job (empty query when the id does not exist). */
	public query function get( required numeric id ) {
		return queryExecute(
			"SELECT id, company, role_title, location, status, date_applied, job_url, notes, created_at, updated_at
			   FROM jobs WHERE id = :id",
			{ id : { value : arguments.id, cfsqltype : "cf_sql_bigint" } },
			{ datasource : variables.datasource }
		);
	}

	/**
	 * Validate form input. Returns an array of error messages (empty = valid).
	 */
	public array function validate( required struct data ) {
		var errors = [];
		var d = arguments.data;

		if ( !len( trim( d.company ?: "" ) ) )    errors.append( "Company is required." );
		if ( !len( trim( d.role_title ?: "" ) ) ) errors.append( "Role title is required." );

		if ( len( d.company ?: "" ) > 200 )    errors.append( "Company must be 200 characters or fewer." );
		if ( len( d.role_title ?: "" ) > 200 ) errors.append( "Role title must be 200 characters or fewer." );
		if ( len( d.location ?: "" ) > 200 )   errors.append( "Location must be 200 characters or fewer." );

		if ( !arrayFind( this.STATUSES, d.status ?: "" ) ) {
			errors.append( "Status is not valid." );
		}

		var applied = trim( d.date_applied ?: "" );
		if ( len( applied ) && !reFind( "^\d{4}-\d{2}-\d{2}$", applied ) ) {
			errors.append( "Date applied must look like YYYY-MM-DD." );
		} else if ( len( applied ) && !isDate( applied ) ) {
			errors.append( "Date applied is not a real date." );
		}

		var url = trim( d.job_url ?: "" );
		if ( len( url ) > 2000 ) {
			errors.append( "Job URL must be 2000 characters or fewer." );
		} else if ( len( url ) && !reFindNoCase( "^https?://\S+$", url ) ) {
			errors.append( "Job URL must start with http:// or https://." );
		}

		return errors;
	}

	/**
	 * Insert (id = 0) or update (id > 0) a job. Input must already be validated.
	 * Returns the job id.
	 */
	public numeric function save( required struct data ) {
		var d = arguments.data;
		var id = val( d.id ?: 0 );
		var applied = trim( d.date_applied ?: "" );
		var params = {
			company      : { value : trim( d.company ),    cfsqltype : "cf_sql_varchar" },
			role_title   : { value : trim( d.role_title ), cfsqltype : "cf_sql_varchar" },
			location     : { value : trim( d.location ?: "" ), cfsqltype : "cf_sql_varchar", null : !len( trim( d.location ?: "" ) ) },
			status       : { value : d.status, cfsqltype : "cf_sql_varchar" },
			date_applied : { value : applied, cfsqltype : "cf_sql_date", null : !len( applied ) },
			job_url      : { value : trim( d.job_url ?: "" ), cfsqltype : "cf_sql_varchar", null : !len( trim( d.job_url ?: "" ) ) },
			notes        : { value : d.notes ?: "", cfsqltype : "cf_sql_clob", null : !len( trim( d.notes ?: "" ) ) }
		};

		if ( id > 0 ) {
			params.id = { value : id, cfsqltype : "cf_sql_bigint" };
			queryExecute(
				"UPDATE jobs
				    SET company = :company, role_title = :role_title, location = :location,
				        status = :status, date_applied = :date_applied, job_url = :job_url,
				        notes = :notes, updated_at = CURRENT_TIMESTAMP
				  WHERE id = :id",
				params,
				{ datasource : variables.datasource }
			);
			return id;
		}

		// "FINAL TABLE (INSERT ...)" is H2 syntax that returns the inserted row, so we
		// get the new id back reliably (JDBC generated-keys differ between CF engines).
		var inserted = queryExecute(
			"SELECT id FROM FINAL TABLE (
				INSERT INTO jobs ( company, role_title, location, status, date_applied, job_url, notes )
				VALUES ( :company, :role_title, :location, :status, :date_applied, :job_url, :notes )
			)",
			params,
			{ datasource : variables.datasource }
		);
		return inserted.id;
	}

	/** Delete a job. Its materials and keywords go with it (ON DELETE CASCADE). */
	public void function delete( required numeric id ) {
		queryExecute(
			"DELETE FROM jobs WHERE id = :id",
			{ id : { value : arguments.id, cfsqltype : "cf_sql_bigint" } },
			{ datasource : variables.datasource }
		);
	}

}
