/**
 * Application.cfc
 *
 * Application settings and lifecycle for JobHunter.
 *   - onApplicationStart : build the services and create the database tables
 *   - onRequestStart     : optional "?reinit=1" to rebuild everything (localhost only)
 *   - onError            : friendly error page
 *
 * The datasource "jobhunter" is NOT defined here. It is created by CommandBox
 * from .cfconfig.json when the server starts (see README.md).
 */
component {

	this.name               = "JobHunter";
	this.sessionManagement  = true;
	this.sessionTimeout     = createTimeSpan( 0, 4, 0, 0 );
	this.setClientCookies   = true;
	this.datasource         = "jobhunter";   // default datasource for queryExecute()
	this.charset.web        = "utf-8";
	this.charset.resource   = "utf-8";

	// Absolute folder this file lives in (works the same on Windows and Linux).
	variables.appRoot = getDirectoryFromPath( getCurrentTemplatePath() );

	// Lets us write  createObject( "component", "model.JobService" )  from anywhere.
	this.mappings[ "/model" ] = variables.appRoot & "model";

	public boolean function onApplicationStart() {
		// Services are created once and shared by all requests (they hold no state
		// except the datasource name, so they are thread-safe).
		application.filesDir  = variables.appRoot & "files";
		application.db        = new model.Database( this.datasource, variables.appRoot & "db/schema.sql" );
		application.jobs      = new model.JobService( this.datasource );
		application.materials = new model.MaterialService( this.datasource );
		application.keywords  = new model.KeywordService( this.datasource );
		application.fileStore = new model.FileService( application.filesDir );

		// Create tables on first run (idempotent, see db/schema.sql).
		// A readable message beats the generic "Event handler exception" wrapper.
		try {
			application.db.ensureSchema();
		} catch ( any e ) {
			throw( type = "JobHunter.DatabaseError",
			       message = "Could not create the database tables: " & e.message,
			       detail = e.detail );
		}
		return true;
	}

	public void function onSessionStart() {
		// Token that every POST form must send back (basic CSRF protection).
		session.csrf = createUUID();
	}

	public boolean function onRequestStart( required string targetPage ) {
		// Re-run onApplicationStart without restarting the server: /?reinit=1
		// Only honoured for requests from this computer.
		if ( structKeyExists( url, "reinit" ) && listFind( "127.0.0.1,0:0:0:0:0:0:0:1,::1", cgi.remote_addr ) ) {
			onApplicationStart();
			session.csrf = createUUID();
		}
		return true;
	}

	public void function onError( required any exception, required string eventName ) {
		// Event-handler errors arrive wrapped; dig down to the real cause.
		var ex = arguments.exception;
		if ( isStruct( ex.rootCause ?: "" ) ) {
			ex = ex.rootCause;                       // Adobe ColdFusion
		} else if ( isStruct( ex.cause ?: "" ) ) {
			ex = ex.cause;                           // Lucee
		}
		cfheader( statusCode = 500 );
		include "includes/header.cfm";
		writeOutput( "<div class=""alert alert-error""><strong>Something went wrong.</strong><br>" );
		writeOutput( encodeForHTML( ex.message ?: "Unknown error" ) );
		if ( len( ex.detail ?: "" ) ) {
			writeOutput( "<br><small>" & encodeForHTML( ex.detail ) & "</small>" );
		}
		writeOutput( "</div><p>If the database is missing, check the datasource <code>jobhunter</code> in <code>.cfconfig.json</code>, then open <a href=""index.cfm?reinit=1"">?reinit=1</a>.</p>" );
		include "includes/footer.cfm";
	}

}
