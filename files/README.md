# files/

Drop your job-search documents here: resumes, cover letters, saved job postings, notes.

JobHunter lists everything in this folder on each job's page, so you can attach a file to a job
(with a type, version and notes). The files stay here; only a reference is stored in the database.

* Everything in this folder except `.gitkeep` and this `README.md` is **git-ignored**, so personal
  documents are never committed.
* The folder is **not** served directly by the web server (`/files/...` returns 403). Attached files
  are downloaded through `download.cfm`.
* Subfolders are not listed; keep files at the top level.
