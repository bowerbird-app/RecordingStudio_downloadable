# frozen_string_literal: true

module RecordingStudioDownloadable
  module Admin
    # Line series for the recording-scoped recent-downloads widget.
    module RecordingDownloadsSeries
      def widget_series(context)
        return [] unless allowed?(context)

        chart_series(context) || []
      end

      def chart_series(context)
        return unless defined?(RecordingStudioMetrics)

        current, = widget_ranges(context)
        RecordingStudioMetrics::Admin.chart_series(
          MetricsRegistration::TIMESERIES_METRIC,
          **series_options(context, current)
        )
      end

      def series_options(context, current)
        {
          admin_context: metrics_context(context, series_relation(context, current)),
          name: Copy.t("history.downloads", default: Copy::STATS_DOWNLOADS),
          interval: :day,
          start_at: current&.begin,
          end_at: current&.end,
          cache: false
        }
      end

      def series_relation(context, current)
        relation = logs(context)
        return relation unless current

        relation.where(occurred_at: current)
      end

      def metrics_context(context, relation)
        ordered = relation.respond_to?(:except) ? relation.except(:order) : relation
        MetricsRegistration.context_for(
          recording: context.access_recording,
          actor: context.current_actor,
          relation: ordered
        )
      end
    end
  end
end
