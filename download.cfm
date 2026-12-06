<!---
	download.cfm?id=<materialId>
	Sends a file that is attached to a job. Only files registered in the
	"materials" table AND present in files/ can be fetched, so this can never be
	used to read arbitrary files. The files/ folder itself is not web-accessible.
--->
<cfparam name="url.id" default="0">
<cfset material = application.materials.get( val( url.id ) )>
<cfif !material.recordCount || !application.fileStore.exists( material.filename )>
	<cfheader statusCode="404">
	<cfabort>
</cfif>
<!--- "attachment" forces a download, so an uploaded .html file is never rendered by the browser. --->
<cfheader name="Content-Disposition" value="attachment; filename=""#replace( material.filename, '"', '', 'all' )#""">
<cfcontent file="#application.fileStore.absolutePath( material.filename )#" type="application/octet-stream">
