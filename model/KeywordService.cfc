/**
 * KeywordService.cfc
 *
 * Data access for the "keywords" table: terms from a job posting, each flagged
 * "matched" once your resume / cover letter covers it.
 */
component accessors="false" {

	public KeywordService function init( required string datasource ) {
		variables.datasource = arguments.datasource;
		return this;
	}

	public query function listForJob( required numeric jobId ) {
		return queryExecute(
			"SELECT id, job_id, keyword, matched FROM keywords WHERE job_id = :job_id ORDER BY LOWER(keyword)",
			{ job_id : { value : arguments.jobId, cfsqltype : "cf_sql_bigint" } },
			{ datasource : variables.datasource }
		);
	}

	/**
	 * Add one or more keywords. Accepts a comma/newline separated string, skips
	 * blanks and keywords the job already has (case-insensitive).
	 * Returns the number of keywords actually added.
	 */
	public numeric function add( required numeric jobId, required string keywords ) {
		var existing = {};
		for ( var row in listForJob( arguments.jobId ) ) {
			existing[ lCase( row.keyword ) ] = true;
		}

		var added = 0;
		for ( var kw in listToArray( replace( arguments.keywords, chr( 10 ), ",", "all" ), "," ) ) {
			kw = left( trim( kw ), 100 );
			if ( !len( kw ) || structKeyExists( existing, lCase( kw ) ) ) continue;

			queryExecute(
				"INSERT INTO keywords ( job_id, keyword, matched ) VALUES ( :job_id, :keyword, FALSE )",
				{
					job_id  : { value : arguments.jobId, cfsqltype : "cf_sql_bigint" },
					keyword : { value : kw,              cfsqltype : "cf_sql_varchar" }
				},
				{ datasource : variables.datasource }
			);
			existing[ lCase( kw ) ] = true;
			added++;
		}
		return added;
	}

	/** Flip the matched flag of one keyword. */
	public void function toggle( required numeric id, required numeric jobId ) {
		queryExecute(
			"UPDATE keywords SET matched = NOT matched WHERE id = :id AND job_id = :job_id",
			{
				id     : { value : arguments.id,    cfsqltype : "cf_sql_bigint" },
				job_id : { value : arguments.jobId, cfsqltype : "cf_sql_bigint" }
			},
			{ datasource : variables.datasource }
		);
	}

	public void function delete( required numeric id, required numeric jobId ) {
		queryExecute(
			"DELETE FROM keywords WHERE id = :id AND job_id = :job_id",
			{
				id     : { value : arguments.id,    cfsqltype : "cf_sql_bigint" },
				job_id : { value : arguments.jobId, cfsqltype : "cf_sql_bigint" }
			},
			{ datasource : variables.datasource }
		);
	}

}
