# frozen_string_literal: true

require_relative "recording_downloads_series"
require_relative "recording_downloads_items"

module RecordingStudioDownloadable
  module Admin
    # Counts for the access recording and its kept subtree. Host types stay
    # out of this module. view_logs is required before any count is shown.
    module RecordingDownloads
      RECENT_WIDGET = "downloads.recent"
      TOTAL_WIDGET = "downloads.total"
      TOP_ITEMS_WIDGET = "downloads.top_items"
      WIDGET_PERIOD = :last_4_weeks
      TOP_LIMIT = 5

      extend RecordingDownloadsSeries
      extend RecordingDownloadsItems

      module_function

      def allowed?(context)
        recording = context.access_recording
        return false if recording.nil?

        Authorization.view_logs_allowed?(actor: context.current_actor, recording: recording)
      end

      def subtree_ids(context)
        recording = context.access_recording
        return [] if recording.nil?

        RecordingStudioAdmin::ScopedRecordings.kept_subtree_ids(recording)
      end

      def logs(context)
        return DownloadLog.none unless allowed?(context)

        ids = subtree_ids(context)
        return DownloadLog.none if ids.empty?

        DownloadLog.where(recording_id: ids)
      end

      def count_between(context, range)
        scoped = logs(context)
        scoped = scoped.where(occurred_at: range) if range
        scoped.count
      end

      def all_time_count(context)
        logs(context).count
      end

      def widget_ranges(context)
        current = context.widget_time_range(default_preset_key: WIDGET_PERIOD)
        return [nil, nil] unless current&.begin && current.end

        span = current.end.to_time - current.begin.to_time
        previous = (current.begin.to_time - span)...current.begin.to_time
        [current, previous]
      end

      def change_label(current_count, previous_count)
        return "0%" if current_count.zero? && previous_count.zero?
        return "+100%" if previous_count.zero?

        percent = ((current_count - previous_count) / previous_count.to_f) * 100
        format("%+.0f%%", percent)
      end

      def period_label(context)
        context.widget_period_label(default_preset_key: WIDGET_PERIOD) || "Last 4 weeks"
      end

      def rollup_path(context, **extra)
        return unless allowed?(context)

        recording = context.access_recording
        return if recording.nil?

        context.scoped_screen_path(ROLLUP_SCREEN_KEY, recording_id: recording.id, **extra)
      end
    end
  end
end
