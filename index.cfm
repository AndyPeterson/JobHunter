<!---
	index.cfm - list of all job prospects, with an optional status filter and search box.
--->
<cfinclude template="includes/functions.cfm">
<cfparam name="url.status" default="">
<cfparam name="url.q" default="">
<cfset request.pageTitle = "Jobs">
<cfset jobs = application.jobs.list( status = url.status, search = url.q )>

<cfinclude template="includes/header.cfm">
<cfoutput>
<div class="page-head">
	<h1>Jobs <span class="muted">(#jobs.recordCount#)</span></h1>
	<form method="get" action="index.cfm" class="inline-form">
		<input type="search" name="q" value="#e( url.q )#" placeholder="Search company, role, location">
		<select name="status">
			<option value="">All statuses</option>
			<cfloop array="#application.jobs.STATUSES#" item="s">
				<option value="#e( s )#" <cfif url.status eq s>selected</cfif>>#e( nice( s ) )#</option>
			</cfloop>
		</select>
		<button type="submit" class="btn">Filter</button>
	</form>
</div>

<cfif jobs.recordCount>
<table class="table">
	<thead>
		<tr><th>Status</th><th>Company</th><th>Role</th><th>Location</th><th>Applied</th><th>Link</th><th></th></tr>
	</thead>
	<tbody>
	<cfloop query="jobs">
		<tr>
			<td><span class="badge badge-#e( jobs.status )#">#e( nice( jobs.status ) )#</span></td>
			<td><a href="job.cfm?id=#e( jobs.id )#">#e( jobs.company )#</a></td>
			<td>#e( jobs.role_title )#</td>
			<td>#e( jobs.location )#</td>
			<td>#fmtDate( jobs.date_applied )#</td>
			<td><cfif len( jobs.job_url )><a href="#e( jobs.job_url )#" target="_blank" rel="noopener noreferrer">Posting &##8599;</a><cfelse>&mdash;</cfif></td>
			<td class="actions">
				<a href="job.cfm?id=#e( jobs.id )#">Edit</a>
				<form method="post" action="job.cfm?id=#e( jobs.id )#" onsubmit="return confirm('Delete this job and its materials/keywords?');">
					#csrfField()#
					<input type="hidden" name="action" value="delete">
					<button type="submit" class="link-danger">Delete</button>
				</form>
			</td>
		</tr>
	</cfloop>
	</tbody>
</table>
<cfelse>
	<div class="empty">
		<p>No jobs found.</p>
		<a class="btn btn-primary" href="job.cfm">Add your first job</a>
	</div>
</cfif>
</cfoutput>
<cfinclude template="includes/footer.cfm">
