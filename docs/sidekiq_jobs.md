# Sidekiq

Background jobs in staging and production are run via [sidekiq](https://sidekiq.org/). You can go to `https://pdc-describe-staging.princeton.edu/describe/sidekiq` or `https://pdc-describe-prod.princeton.edu/describe/sidekiq` to see the sidekiq dashboard.

Sidekiq jobs are stored in a central redis on pdc-describe-redis-prod1.lib.princeton.edu or pdc-describe-redis-staging1.lib.princeton.edu.  Sidekiq then has workers on each application box working off the list of jobs for staging or production

```mermaid
---
title: Sidekiq Environment
---
graph TD
redis@{ shape: lin-cyl, label: "Central Redis" }
subgraph Application Sever
   rails1[Rails application]
   workers1[Sidekiq Workers]
end

subgraph Application Sever
   rails2[Rails application]
   workers2[Sidekiq Workers]
end
rails1 --> redis
rails2 --> redis
workers2 <--> redis
workers1 <--> redis
```
## Failures

To view the failed jobs queue you can go to: https://pdc-describe-prod.princeton.edu/describe/sidekiq/morgue

If there are jobs in the "dead" queue the work-around to retry these jobs is as follow:

* Go to the morgue tab click the "retry all" button at the bottom of the page. The jobs usually succeed when retried. (**Be careful the "delete all" button is next to the "retry all" button, don't click it**).

## Queues
Sidekiq queues are configured in Princeton-Ansbile.  We set up multiple services to run the different queues.  These services process the queues in different order so no queue will ever get stuck.

### High
The high queue is utilized for publishing works and moving files from pre-curation to post-curation

### Low
The low queue is utilized for processing the upload snapshot jobs.  These update the data show on the work page

### Mailers
The mailer queue is used for sending out all mail except the publish mail, which is sent on the high queue so it occurs after the files have been moved.

### Default
The default queue is used for all the other random jobs the system has.

 is important that you access the Sidekiq interface through the tabs that the Capistrano task opened because those tabs point directly to each of the individual servers. If you go through the load balancer the retry does not work.
