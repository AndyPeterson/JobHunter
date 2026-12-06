<!---
	job.cfm - add / edit one job, plus its materials and keywords.

	GET  job.cfm            -> empty "add" form
	GET  job.cfm?id=12      -> edit job 12 (materials + keywords sections appear)
	POST job.cfm[?id=12]    -> form.action decides what happens:
	      save | delete | addMaterial | deleteMaterial | addKeywords | toggleKeyword | deleteKeyword
	Every successful POST redirects (Post/Redirect/Get) so a refresh never re-submits.
--->
<cfinclude template="includes/functions.cfm">
<cfparam name="url.id" default="0">
<cfparam name="form.action" default="">

<cfset jobId = isNumeric( url.id ) ? int( url.id ) : 0>
<cfset errors = []>

<!--- Form values: defaults for a new job; replaced by the DB row or by the rejected POST below. --->
<cfset jobForm = { id: jobId, company: "", role_title: "", location: "", status: "wishlist", date_applied: "", job_url: "", notes: "" }>
<cfset materialForm = { type: "resume", filename: "", version: "", notes: "" }>

<!--- When editing, the job must exist. --->
<cfif jobId gt 0>
	<cfset jobRow = application.jobs.get( jobId )>
	<cfif !jobRow.recordCount>
		<cfset flash( "That job no longer exists.", "error" )>
		<cflocation url="index.cfm" addtoken="false">
	</cfif>
	<cfset jobForm.company      = jobRow.company>
	<cfset jobForm.role_title   = jobRow.role_title>
	<cfset jobForm.location     = jobRow.location>
	<cfset jobForm.status       = jobRow.status>
	<cfset jobForm.date_applied = isDate( jobRow.date_applied ) ? dateFormat( jobRow.date_applied, "yyyy-mm-dd" ) : "">
	<cfset jobForm.job_url      = jobRow.job_url>
	<cfset jobForm.notes        = jobRow.notes>
</cfif>

<!--- ============================ POST handling ============================ --->
<cfif cgi.request_method eq "POST">
	<cfif !csrfOk()>
		<cfset arrayAppend( errors, "Your session expired. Please try again." )>
	<cfelse>
		<cfswitch expression="#form.action#">

			<cfcase value="save">
				<cfloop list="company,role_title,location,status,date_applied,job_url,notes" item="f">
					<cfset jobForm[ f ] = trim( form[ f ] ?: "" )>
				</cfloop>
				<cfset errors = application.jobs.validate( jobForm )>
				<cfif !arrayLen( errors )>
					<cfset savedId = application.jobs.save( jobForm )>
					<cfset flash( jobId gt 0 ? "Job saved." : "Job added. You can now attach files and keywords." )>
					<cflocation url="job.cfm?id=#savedId#" addtoken="false">
				</cfif>
			</cfcase>

			<cfcase value="delete">
				<cfif jobId gt 0>
					<cfset application.jobs.delete( jobId )>
					<cfset flash( "Job deleted." )>
				</cfif>
				<cflocation url="index.cfm" addtoken="false">
			</cfcase>

			<cfcase value="addMaterial">
				<cfloop list="type,filename,version,notes" item="f">
					<cfset materialForm[ f ] = trim( form[ f ] ?: "" )>
				</cfloop>
				<cfset errors = application.materials.validate( materialForm )>
				<!--- The file name must be a real file currently in files/ (blocks path tricks). --->
				<cfif !application.fileStore.exists( materialForm.filename )>
					<cfset arrayAppend( errors, "Choose a file from the files/ folder." )>
				</cfif>
				<cfif !arrayLen( errors ) && jobId gt 0>
					<cfset application.materials.add(
						jobId    = jobId,
						type     = materialForm.type,
						filename = materialForm.filename,
						path     = application.fileStore.relativePath( materialForm.filename ),
						version  = materialForm.version,
						notes    = materialForm.notes
					)>
					<cfset flash( "Attached #materialForm.filename#." )>
					<cflocation url="job.cfm?id=#jobId###materials" addtoken="false">
				</cfif>
			</cfcase>

			<cfcase value="deleteMaterial">
				<cfset application.materials.delete( val( form.material_id ?: 0 ), jobId )>
				<cfset flash( "Material removed (the file is still in files/)." )>
				<cflocation url="job.cfm?id=#jobId###materials" addtoken="false">
			</cfcase>

			<cfcase value="addKeywords">
				<cfset added = application.keywords.add( jobId, left( form.keywords ?: "", 2000 ) )>
				<cfset flash( added & " keyword(s) added." )>
				<cflocation url="job.cfm?id=#jobId###keywords" addtoken="false">
			</cfcase>

			<cfcase value="toggleKeyword">
				<cfset application.keywords.toggle( val( form.keyword_id ?: 0 ), jobId )>
				<cflocation url="job.cfm?id=#jobId###keywords" addtoken="false">
			</cfcase>

			<cfcase value="deleteKeyword">
				<cfset application.keywords.delete( val( form.keyword_id ?: 0 ), jobId )>
				<cflocation url="job.cfm?id=#jobId###keywords" addtoken="false">
			</cfcase>

		</cfswitch>
	</cfif>
</cfif>

<!--- ============================== View data ============================== --->
<cfset request.pageTitle = jobId gt 0 ? "Edit job" : "Add job">
<cfif jobId gt 0>
	<cfset materials = application.materials.listForJob( jobId )>
	<cfset keywords  = application.keywords.listForJob( jobId )>
	<cfset availableFiles = application.fileStore.list()>
</cfif>

<cfinclude template="includes/header.cfm">
<cfoutput>
<h1>#jobId gt 0 ? "Edit job" : "Add job"#</h1>

<cfif arrayLen( errors )>
	<div class="alert alert-error">
		<strong>Please fix the following:</strong>
		<ul><cfloop array="#errors#" item="msg"><li>#e( msg )#</li></cfloop></ul>
	</div>
</cfif>

<!--- ---------------------------- Job details ---------------------------- --->
<form method="post" action="job.cfm?id=#jobId#" class="card form-grid">
	#csrfField()#
	<input type="hidden" name="action" value="save">

	<label>Company *
		<input type="text" name="company" value="#e( jobForm.company )#" maxlength="200" required>
	</label>
	<label>Role title *
		<input type="text" name="role_title" value="#e( jobForm.role_title )#" maxlength="200" required>
	</label>
	<label>Location
		<input type="text" name="location" value="#e( jobForm.location )#" maxlength="200" placeholder="City, State or Remote">
	</label>
	<label>Status
		<select name="status">
			<cfloop array="#application.jobs.STATUSES#" item="s">
				<option value="#e( s )#" <cfif jobForm.status eq s>selected</cfif>>#e( nice( s ) )#</option>
			</cfloop>
		</select>
	</label>
	<label>Date applied
		<input type="date" name="date_applied" value="#e( jobForm.date_applied )#">
	</label>
	<label>Job posting URL
		<input type="url" name="job_url" value="#e( jobForm.job_url )#" maxlength="2000" placeholder="https://...">
	</label>
	<label class="wide">Notes
		<textarea name="notes" rows="5">#e( jobForm.notes )#</textarea>
	</label>

	<div class="wide form-actions">
		<button type="submit" class="btn btn-primary">#jobId gt 0 ? "Save changes" : "Add job"#</button>
		<a class="btn" href="index.cfm">Cancel</a>
	</div>
</form>

<cfif jobId gt 0>
<!--- ----------------------------- Materials ----------------------------- --->
<section id="materials" class="card">
	<h2>Materials</h2>
	<p class="muted">Files live in the <code>files/</code> folder of the project. Drop a resume or cover letter there, then attach it to this job.</p>

	<cfif materials.recordCount>
	<table class="table">
		<thead><tr><th>Type</th><th>File</th><th>Version</th><th>Notes</th><th></th></tr></thead>
		<tbody>
		<cfloop query="materials">
			<tr>
				<td>#e( nice( materials.type ) )#</td>
				<td>
					<cfif application.fileStore.exists( materials.filename )>
						<a href="download.cfm?id=#e( materials.id )#">#e( materials.filename )#</a>
					<cfelse>
						#e( materials.filename )# <span class="badge badge-rejected" title="Not found in files/">missing</span>
					</cfif>
					<div class="muted small">#e( materials.path )#</div>
				</td>
				<td>#e( materials.version )#</td>
				<td>#e( materials.notes )#</td>
				<td class="actions">
					<form method="post" action="job.cfm?id=#jobId#">
						#csrfField()#
						<input type="hidden" name="action" value="deleteMaterial">
						<input type="hidden" name="material_id" value="#e( materials.id )#">
						<button type="submit" class="link-danger">Remove</button>
					</form>
				</td>
			</tr>
		</cfloop>
		</tbody>
	</table>
	<cfelse>
		<p class="muted">Nothing attached yet.</p>
	</cfif>

	<h3>Attach a file</h3>
	<cfif availableFiles.recordCount>
	<form method="post" action="job.cfm?id=#jobId#" class="form-grid">
		#csrfField()#
		<input type="hidden" name="action" value="addMaterial">
		<label>File
			<select name="filename" required>
				<option value="">Choose a file&hellip;</option>
				<cfloop query="availableFiles">
					<option value="#e( availableFiles.name )#" <cfif materialForm.filename eq availableFiles.name>selected</cfif>>#e( availableFiles.name )# (#e( fmtSize( availableFiles.size ) )#)</option>
				</cfloop>
			</select>
		</label>
		<label>Type
			<select name="type">
				<cfloop array="#application.materials.TYPES#" item="t">
					<option value="#e( t )#" <cfif materialForm.type eq t>selected</cfif>>#e( nice( t ) )#</option>
				</cfloop>
			</select>
		</label>
		<label>Version
			<input type="text" name="version" value="#e( materialForm.version )#" maxlength="50" placeholder="e.g. v3 or 2026-12">
		</label>
		<label>Notes
			<input type="text" name="notes" value="#e( materialForm.notes )#" maxlength="2000">
		</label>
		<div class="wide form-actions"><button type="submit" class="btn btn-primary">Attach</button></div>
	</form>
	<cfelse>
		<p class="muted">No files found. Copy a document into the <code>files/</code> folder and reload this page.</p>
	</cfif>
</section>

<!--- ----------------------------- Keywords ------------------------------ --->
<section id="keywords" class="card">
	<h2>Keywords</h2>
	<p class="muted">Terms from the posting. Click a keyword to toggle <em>matched</em> once your resume covers it.</p>

	<cfif keywords.recordCount>
	<ul class="chips">
		<cfloop query="keywords">
			<li class="chip <cfif keywords.matched>chip-matched</cfif>">
				<form method="post" action="job.cfm?id=#jobId#">
					#csrfField()#
					<input type="hidden" name="keyword_id" value="#e( keywords.id )#">
					<button type="submit" name="action" value="toggleKeyword" title="Toggle matched"><cfif keywords.matched>&check; </cfif>#e( keywords.keyword )#</button>
					<button type="submit" name="action" value="deleteKeyword" class="chip-x" title="Delete keyword">&times;</button>
				</form>
			</li>
		</cfloop>
	</ul>
	<cfelse>
		<p class="muted">No keywords yet.</p>
	</cfif>

	<form method="post" action="job.cfm?id=#jobId#" class="inline-form">
		#csrfField()#
		<input type="hidden" name="action" value="addKeywords">
		<input type="text" name="keywords" placeholder="ColdFusion, SQL, REST (comma separated)" maxlength="2000" required>
		<button type="submit" class="btn btn-primary">Add</button>
	</form>
</section>

<!--- ---------------------------- Danger zone ---------------------------- --->
<form method="post" action="job.cfm?id=#jobId#" onsubmit="return confirm('Delete this job and its materials/keywords?');" class="danger-zone">
	#csrfField()#
	<input type="hidden" name="action" value="delete">
	<button type="submit" class="btn btn-danger">Delete this job</button>
</form>
</cfif>
</cfoutput>
<cfinclude template="includes/footer.cfm">
