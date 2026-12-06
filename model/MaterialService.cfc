/**
 * MaterialService.cfc
 *
 * Data access for the "materials" table: files from files/ attached to a job.
 * (The files themselves are never copied or modified; we only record a reference.)
 */
component accessors="false" {

	this.TYPES = [ "resume", "cover_letter", "other" ];

	public MaterialService function init( required string datasource ) {
		variables.datasource = arguments.datasource;
		return this;
	}

	public query function listForJob( required numeric jobId ) {
		return queryExecute(
			"SELECT id, job_id, type, filename, version, path, notes
			   FROM materials WHERE job_id = :job_id ORDER BY id",
			{ job_id : { value : arguments.jobId, cfsqltype : "cf_sql_bigint" } },
			{ datasource : variables.datasource }
		);
	}

	public query function get( required numeric id ) {
		return queryExecute(
			"SELECT id, job_id, type, filename, version, path, notes FROM materials WHERE id = :id",
			{ id : { value : arguments.id, cfsqltype : "cf_sql_bigint" } },
			{ datasource : variables.datasource }
		);
	}

	/** Returns an array of error messages (empty = valid). Filename existence is checked by the caller. */
	public array function validate( required struct data ) {
		var errors = [];
		if ( !arrayFind( this.TYPES, arguments.data.type ?: "" ) ) errors.append( "Material type is not valid." );
		if ( len( arguments.data.version ?: "" ) > 50 )   errors.append( "Version must be 50 characters or fewer." );
		if ( len( arguments.data.notes ?: "" ) > 2000 )   errors.append( "Notes must be 2000 characters or fewer." );
		return errors;
	}

	public void function add(
		required numeric jobId,
		required string  type,
		required string  filename,
		required string  path,
		string version = "",
		string notes   = ""
	) {
		queryExecute(
			"INSERT INTO materials ( job_id, type, filename, version, path, notes )
			 VALUES ( :job_id, :type, :filename, :version, :path, :notes )",
			{
				job_id   : { value : arguments.jobId,    cfsqltype : "cf_sql_bigint" },
				type     : { value : arguments.type,     cfsqltype : "cf_sql_varchar" },
				filename : { value : arguments.filename, cfsqltype : "cf_sql_varchar" },
				version  : { value : trim( arguments.version ), cfsqltype : "cf_sql_varchar", null : !len( trim( arguments.version ) ) },
				path     : { value : arguments.path,     cfsqltype : "cf_sql_varchar" },
				notes    : { value : trim( arguments.notes ),   cfsqltype : "cf_sql_varchar", null : !len( trim( arguments.notes ) ) }
			},
			{ datasource : variables.datasource }
		);
	}

	/** Detach a material from a job (the file itself stays in files/). */
	public void function delete( required numeric id, required numeric jobId ) {
		queryExecute(
			"DELETE FROM materials WHERE id = :id AND job_id = :job_id",
			{
				id     : { value : arguments.id,    cfsqltype : "cf_sql_bigint" },
				job_id : { value : arguments.jobId, cfsqltype : "cf_sql_bigint" }
			},
			{ datasource : variables.datasource }
		);
	}

}
