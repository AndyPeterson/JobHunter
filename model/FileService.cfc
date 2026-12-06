/**
 * FileService.cfc
 *
 * Lists the documents the user dropped into the files/ folder and resolves a
 * file name to a safe path. Nothing else in the app touches the file system,
 * which keeps path-traversal handling in one place.
 */
component accessors="false" {

	// Housekeeping files that live in files/ but are not user documents.
	variables.IGNORED = [ ".gitkeep", "readme.md" ];

	public FileService function init( required string filesDir ) {
		variables.filesDir = arguments.filesDir;
		return this;
	}

	/**
	 * All user files in files/ (not recursive), sorted by name.
	 * Columns: name, size, dateLastModified
	 */
	public query function list() {
		var all = directoryList( variables.filesDir, false, "query", "", "name ASC" );
		return queryExecute(
			"SELECT name, size, dateLastModified FROM all
			  WHERE type = 'File' AND name NOT LIKE '.%' AND LOWER(name) <> 'readme.md'
			  ORDER BY name",
			{},
			{ dbtype : "query" }
		);
	}

	/**
	 * Is this a plain file name that currently exists in files/?
	 * Rejects anything containing a path separator, so "../x" can never match.
	 */
	public boolean function exists( required string filename ) {
		var n = arguments.filename;
		if ( !len( n ) || n != getFileFromPath( n ) || find( "..", n ) || left( n, 1 ) == "." ) return false;
		if ( arrayFindNoCase( variables.IGNORED, n ) ) return false;
		return fileExists( absolutePath( n ) );
	}

	/** Absolute path of a file in files/ (call exists() first). */
	public string function absolutePath( required string filename ) {
		return variables.filesDir & "/" & arguments.filename;
	}

	/** The portable path we store in the database, e.g. "files/resume.pdf". */
	public string function relativePath( required string filename ) {
		return "files/" & arguments.filename;
	}

}
