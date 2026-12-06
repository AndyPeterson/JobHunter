<cfscript>
/**
 * Small view helpers, included by header.cfm.
 */

/** Encode for HTML body/attributes. Shorthand used throughout the views. */
function e( any value = "" ) {
	return encodeForHTML( toString( arguments.value ) );
}

/** "cover_letter" -> "Cover Letter" */
function nice( required string value ) {
	var words = [];
	for ( var w in listToArray( arguments.value, "_" ) ) {
		words.append( uCase( left( w, 1 ) ) & mid( w, 2, len( w ) ) );
	}
	return arrayToList( words, " " );
}

/** Format a date column, or an em dash when empty. */
function fmtDate( any value ) {
	return isDate( arguments.value ?: "" ) ? dateFormat( arguments.value, "yyyy-mm-dd" ) : "&mdash;";
}

/** Hidden CSRF input for POST forms. */
function csrfField() {
	return "<input type=""hidden"" name=""csrf"" value=""" & e( session.csrf ) & """>";
}

/** True when the submitted form carries the session's CSRF token. */
function csrfOk() {
	return structKeyExists( form, "csrf" ) && compare( form.csrf, session.csrf ) == 0;
}

/** Store a one-time message to show after a redirect. type: success | error */
function flash( required string message, string type = "success" ) {
	session.flash = { message : arguments.message, type : arguments.type };
}

/** Human readable file size. */
function fmtSize( required numeric bytes ) {
	if ( arguments.bytes < 1024 ) return arguments.bytes & " B";
	if ( arguments.bytes < 1048576 ) return numberFormat( arguments.bytes / 1024, "9.9" ) & " KB";
	return numberFormat( arguments.bytes / 1048576, "9.9" ) & " MB";
}
</cfscript>
