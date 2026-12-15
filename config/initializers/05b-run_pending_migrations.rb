#-- copyright
# OpenProject is an open source project management software.
# Copyright (C) the OpenProject GmbH
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License version 3.
#
# OpenProject is a fork of ChiliProject, which is a fork of Redmine. The copyright follows:
# Copyright (C) 2006-2013 Jean-Philippe Lang
# Copyright (C) 2010-2013 the ChiliProject Team
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# See COPYRIGHT and LICENSE files for more details.
#++

# Vercel serverless has no persistent process, so `rake db:migrate` never runs
# at deploy time (the @vercel/ruby builder only runs `bundle install`). Apply
# any pending migrations during boot instead.
#
# This initializer is named `05b-` so it loads *before*
# `06-pending_migrations_check.rb`, which aborts the process in production
# while migrations are still pending.
#
# A blocking Postgres advisory lock serialises concurrent cold starts (the
# second process waits, then re-checks and skips). Every migration records its
# version in `schema_migrations`, so an interrupted run simply resumes on the
# next boot.

if defined?(ActiveRecord::Base) && Rails.env.production?
  begin
    connection = ActiveRecord::Base.connection

    if connection.migration_context.needs_migration?
      lock_id = 9_210_447_112
      connection.execute("SELECT pg_advisory_lock(#{lock_id})")

      begin
        # Re-check inside the lock: another process may have migrated already.
        if connection.migration_context.needs_migration?
          connection.migration_context.migrate
        end
      ensure
        connection.execute("SELECT pg_advisory_unlock(#{lock_id})")
      end
    end
  rescue => e
    warn "[boot-migrations] #{e.class}: #{e.message}"
    warn e.backtrace.first(5).join("\n")
  end
end
