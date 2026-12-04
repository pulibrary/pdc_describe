# pdc_describe

Cataloging application for PDC content and more

[![CircleCI](https://circleci.com/gh/pulibrary/pdc_describe/tree/main.svg?style=svg)](https://circleci.com/gh/pulibrary/pdc_describe/tree/main)

[![Coverage Status](https://coveralls.io/repos/github/pulibrary/pdc_describe/badge.svg?branch=main)](https://coveralls.io/github/pulibrary/pdc_describe?branch=main)

## Local development

This project uses [devbox](https://www.jetify.com/devbox) to manage system dependencies, and [lando](https://lando.dev/)/docker to run services (postgres). 

### Setup

> **Notes**
1. Set up local AWS credentials
   1. Put a stanza like this in your UNIX setup environment (e.g., `.zshrc` or `.bashrc`). Get the AWS secrets from the staging server:
   ```
   # AWS settings for PDC Describe
   # (copied these values from ENV staging)
   export AWS_S3_POST_CURATE_BUCKET="pdc-describe-staging-postcuration"
   export AWS_S3_PRE_CURATE_BUCKET="pdc-describe-staging-precuration"
   export AWS_S3_SECRET_KEY="AWS_S3_SECRET_KEY"
   export AWS_S3_POST_CURATE_REGION="us-east-1"
   export AWS_S3_PRE_CURATE_REGION="us-east-1"
   export AWS_S3_KEY_ID="AWS_S3_KEY_ID"
   ```

1. Install Devbox (see `./bin/first-time-setup.sh`).

2. Start a devbox shell:

   ```sh
   devbox shell
   ```

3. Install Ruby gems and JS dependencies:

   ```sh
   devbox run deps
   ```

4. Start the services

    Start and initialize solr and database services with:
    ```
    bundle exec rake servers:start
    ```

6. Run tests:
* Faster: `bundle exec rspec spec`
* Run in browser: `RUN_IN_BROWSER=true bundle exec rspec spec`
  1. In theory autobuild settings in vite.config.mts should cause Vite to build the assets when you run the test automatically. This may not happen.
     If you get errors in the tests related to your Vue.js components not running you can run the vite test server
     ```
     bin/vite dev --mode=test
     ```

#### Troubleshooting sqlite
If you are having trouble installing sqlite3 on an M-series mac, try making a file called `.bundle/config` and put this into it (this assumes you're using homebrew) [Source](https://github.com/sparklemotion/sqlite3-ruby/blob/main/INSTALLATION.md):

```
---
BUNDLE_BUILD__SQLITE3: "--enable-system-libraries --with-sqlite3-include=/opt/homebrew/opt/sqlite/include --with-sqlite3-lib=/opt/homebrew/opt/sqlite/lib --with-sqlite-cflags='-DSQLITE_DEFAULT_CACHE_SIZE=9999 -DSQLITE_DEFAULT_PAGE_SIZE=4444'"
```

### Starting / stopping services
We use lando to run services required for both test and development environments.

Start and initialize database services with:

`bundle exec rake servers:start`

To stop database services:

`bundle exec rake servers:stop` or `lando stop`

### Starting the development server
1. `bundle exec rails s -p 3000`
2. Access application at [http://localhost:3000/](http://localhost:3000/)
   1. In theory autobuild settings in vite.config.mts should cause Vite to build the assets when you run the test automatically. This may not happen.
      If you get errors in the console related loading the javascript (`Failed to load resource: the server responded with a status of 502 (Bad Gateway) application.js`), you can run the vite dev server
      ```
      bin/vite dev
      ```

### Give yourself admin privs in your local dev instance
1. Login at [http://localhost:3000/](http://localhost:3000/) so a `User` exists.
2. Enter the rails console: `bundle exec rails console`
3. Elevate your privs: `User.new_super_admin("your NetID here")`

Separate from admin, users may also be [given permission](docs/how_to_add_postdated_provenance.md) to add post-dated notes in the provenance / change log.

### Development with AWS resources
Tests should never depend on outside resources, and it's best minimize dependencies during development, too, but it can be useful. To give your local instance access to the staging S3 create `~/s3-envvars.sh`:
```
export AWS_S3_PRE_CURATE_BUCKET=pdc-describe-staging-precuration
export AWS_S3_POST_CURATE_BUCKET=pdc-describe-staging-postcuration
export AWS_S3_DSPACE_BUCKET=prds-dataspace
export AWS_S3_DSPACE_REGION=us-east-1
# For these last two, open Lastpass and look under `princeton_ansible/RDSS Globus AWS`:
export AWS_S3_KEY_ID=...
export AWS_S3_SECRET_KEY=...
```
Then source this file before starting rails:
```
$ . ~/s3-envvars.sh; bundle exec rails s -p 3000
```

By default `storage.yml` is also configured to use local storage instead of connecting to AWS. Make sure you update your local copy as indicated inside the file if you want to use AWS.

## DataCite integration
We use DataCite to mint DOIs and in production you must to define the `DATACITE_*` environment values indicated [here](https://github.com/pulibrary/princeton_ansible/blob/main/group_vars/pdc_describe/production.yml) for the system to run. During development if you do not set these values the system will use a hard-coded DOI.

## Release and deployment

RDSS uses the same [release and deployment process](https://github.com/pulibrary/rdss-handbook/blob/main/release_process.md) for all projects.

## Admin users in Production
To add a new user as an admin (e.g., so they can migrate data from DataSpace), use the rails console on the production system:
```
irb(main):010:0> user = User.find_by(uid: 'hb0344')
irb(main):015:0> user.add_role(:group_admin, Group.plasma_laboratory)
irb(main):016:0> user.add_role(:group_admin, Group.research_data)
```

_Please note that this grants the user access to the [Sidekiq dashboard](https://github.com/sidekiq/sidekiq) (i. e. the web UI for monitoring background jobs)._

## PPPL submitters
To allow a non-admin user to submit only to the PPPL group and its communities and subcommunities, that user's default Group must be set to the Princeton Plasma Physics Lab and their roles must be updated. To do this, use the Rake task `users:make_pppl_user` and pass the `netid` of the user to update:

```
bundle exec rake users:make_pppl_user[xx123]
```

## Viewing the Application outside of the load balancer
To view the application on a specific server you can utilize capistrano to tunnel into the server and open up a browser.

The following would open up a browser to the web application after deploying.  This will allow the developer to verify that the deployment was successful prior to deploying the secondary.
```
cap production_primary application:webapp
```
**Note** to login you must hand edit the response url to have `http` instead of `https`.  Otherwise read operations work fairly well.  Edit (POST/PUT) operations do not seem to work.

## Rolling deployments to production
We utilize rolling deployments to production.  When a new release is ready to deploy
  1. remove the first machine from the loadbalancer
     ```
     cap --hosts=pdc-describe-prod1.princeton.edu production application:remove_from_nginx
     ```
  1. run any ansible updates if needed (Must be setup with pip before running the command below)
     ```
     ansible-playbook playbooks/pdc_describe.yml  --limit pdc-describe-prod1.princeton.edu -e runtime_env=production
     ```
  1. Run capistrano deploy on the first machine
     ```
     cap --hosts=pdc-describe-prod1.princeton.edu production deploy
     ```
  1. verify that the deployment was successful utilizing capistrano
     ```
     cap  --hosts=pdc-describe-prod1.princeton.edu production application:webapp
     ```
  1. Add the machine back into the loadblancer
     ```
     cap --hosts=pdc-describe-prod1.princeton.edu production application:serve_from_nginx
     ```
    1. remove the secondary machine from the loadbalancer
     ```
     cap --hosts=pdc-describe-prod2.princeton.edu production application:remove_from_nginx
     ```
  1. run any ansible updates if needed (Must be setup with pip before running the command below)
     ```
     ansible-playbook playbooks/pdc_describe.yml  --limit pdc-describe-prod2.princeton.edu -e runtime_env=production
     ```
  1. Run capistrano deploy on the first machine
     ```
     cap --hosts=pdc-describe-prod2.princeton.edu production deploy
     ```
  1. verify that the deployment was successful utilizing capistrano
     ```
     cap  --hosts=pdc-describe-prod2.princeton.edu production application:webapp
     ```
  1. Add the machine back into the loadblancer
     ```
     cap --hosts=pdc-describe-prod2.princeton.edu production application:serve_from_nginx
     ```

## Documnetation
# PDC Describe Docs Index

Index of the files in [`docs/`](https://github.com/pulibrary/pdc_describe/tree/main/docs) (as of 2026-12-04).

| File | Topic |
|------|-------|
| [bulk_metadata_updates](https://github.com/pulibrary/pdc_describe/blob/main/docs/bulk_metadata_updates.md) | Bulk Metadata Updates |
| [file_and_directory_counts](https://github.com/pulibrary/pdc_describe/blob/main/docs/file_and_directory_counts.md) | File and directory counts in PDC |
| [guest_access_account](https://github.com/pulibrary/pdc_describe/blob/main/docs/guest_access_account.md) | Guest Accounts |
| [how_to_add_postdated_provenance](https://github.com/pulibrary/pdc_describe/blob/main/docs/how_to_add_postdated_provenance.md) | How to add postdated provenance |
| [how_to_delete_a_work](https://github.com/pulibrary/pdc_describe/blob/main/docs/how_to_delete_a_work.md) | How to delete a work |
| [how_to_generate_migration_spreadsheet](https://github.com/pulibrary/pdc_describe/blob/main/docs/how_to_generate_migration_spreadsheet.md) | How to generate a migration spreadsheet |
| [mail](https://github.com/pulibrary/pdc_describe/blob/main/docs/mail.md) | Mailcatcher & Emails vs Notifications |
| [manually_release_embargo](https://github.com/pulibrary/pdc_describe/blob/main/docs/mainually_release_embargo.md) | Release an Embargo |
| [monitoring](https://github.com/pulibrary/pdc_describe/blob/main/docs/monitoring.md) | Monitoring |
| [orcid_import](https://github.com/pulibrary/pdc_describe/blob/main/docs/orcid_import.md) | ORCID ID import |
| [preservation_recreate](https://github.com/pulibrary/pdc_describe/blob/main/docs/preservation_recreate.md) | Preservation |
| [rebuild_servers](https://github.com/pulibrary/pdc_describe/blob/main/docs/rebuild_servers.md) | Rebuilding the servers |
| [revoke_a_work](https://github.com/pulibrary/pdc_describe/blob/main/docs/revoke_a_work.md) | Revoking a Work |
| [s3_log_files](https://github.com/pulibrary/pdc_describe/blob/main/docs/s3_log_files.md) | S3 Log Files |
| [sidekiq_jobs](https://github.com/pulibrary/pdc_describe/blob/main/docs/sidekiq_jobs.md) | Background Jobs and how we configure Sidekiq |
| [smoke_test](https://github.com/pulibrary/pdc_describe/blob/main/docs/smoke_test.md) | Performing a manual smoke test of the system |
| [test_data_in_production](https://github.com/pulibrary/pdc_describe/blob/main/docs/test_data_in_production.md) | How to move data from test fixtures to production |
| [wizard_flow](https://github.com/pulibrary/pdc_describe/blob/main/docs/wizard_flow.md) | Wizard flow |
| [work_states](https://github.com/pulibrary/pdc_describe/blob/main/docs/work_states.md) | Work States |


