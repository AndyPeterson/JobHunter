/**
 * Database.cfc
 *
 * Creates the JobHunter tables if they do not exist yet by running db/schema.sql.
 * The script is idempotent (CREATE ... IF NOT EXISTS), so running it on every
 * application start is safe and cheap.
 */
component accessors="false" {

	/**
	 * @datasource Name of the datasource (defined in .cfconfig.json)
	 * @schemaFile Absolute path to db/schema.sql
	 */
	public Database function init( required string datasource, required string schemaFile ) {
		variables.datasource = arguments.datasource;
		variables.schemaFile = arguments.schemaFile;
		return this;
	}

	/**
	 * Run every statement in schema.sql. Returns the number of statements executed.
	 */
	public numeric function ensureSchema() {
		var statements = splitStatements( fileRead( variables.schemaFile, "utf-8" ) );
		for ( var sql in statements ) {
			// No user input is ever part of these statements, so there is nothing to bind.
			queryExecute( sql, {}, { datasource : variables.datasource } );
		}
		return arrayLen( statements );
	}

	/**
	 * Split a SQL script into single statements.
	 * Full-line "--" comments are dropped, then the text is split on semicolons.
	 */
	private array function splitStatements( required string script ) {
		var kept = [];
		for ( var line in listToArray( arguments.script, chr( 10 ) ) ) {
			if ( left( trim( line ), 2 ) != "--" ) {
				kept.append( line );
			}
		}
		var result = [];
		for ( var chunk in listToArray( arrayToList( kept, chr( 10 ) ), ";" ) ) {
			if ( len( trim( chunk ) ) ) {
				result.append( trim( chunk ) );
			}
		}
		return result;
	}

}
