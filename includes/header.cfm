<!--- Shared page header. Set request.pageTitle before including. --->
<!--- Pages include functions.cfm first (job.cfm needs it before any output); error pages may not. --->
<cfif !structKeyExists( variables, "e" )><cfinclude template="functions.cfm"></cfif>
<cfparam name="request.pageTitle" default="JobHunter">
<cfoutput><!DOCTYPE html>
<html lang="en">
<head>
	<meta charset="utf-8">
	<meta name="viewport" content="width=device-width, initial-scale=1">
	<title>#e( request.pageTitle )# &middot; JobHunter</title>
	<link rel="stylesheet" href="assets/style.css">
</head>
<body>
<header class="site-header">
	<div class="container">
		<a class="brand" href="index.cfm">JobHunter</a>
		<nav><a href="index.cfm">All jobs</a> <a class="btn btn-primary" href="job.cfm">+ Add job</a></nav>
	</div>
</header>
<main class="container">
<cfif isDefined( "session" ) && structKeyExists( session, "flash" )>
	<div class="alert alert-#e( session.flash.type )#">#e( session.flash.message )#</div>
	<cfset structDelete( session, "flash" )>
</cfif>
</cfoutput>
