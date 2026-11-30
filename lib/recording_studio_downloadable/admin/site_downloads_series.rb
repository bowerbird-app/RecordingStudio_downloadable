# frozen_string_literal: true

module RecordingStudioDownloadable
  module Admin
    # Metrics series for the site download chart and the over-time widget.
    module SiteDownloadsSeries
      def widget_series(context)
        current, = widget_ranges(context)
        chart_series(context, start_at: current&.begin, end_at: current&.end, interval: :day)
      end

      def screen_series(context)
        relation = chart_relation(context)
        start_at, end_at = chart_bounds(context.filter_value(:period), relation)
        interval = (context.filter_value(:group_by) || :week).to_sym
        chart_series(context, start_at: start_at, end_at: end_at, interval: interval, relation: relation)
      end

      def chart_series(context, start_at:, end_at:, interval:, relation: nil)
        return [] unless defined?(RecordingStudioMetrics)

        RecordingStudioMetrics::Admin.chart_series(
          MetricsRegistration::TIMESERIES_METRIC,
          admin_context: context,
          **chart_metric(start_at: start_at, end_at: end_at, interval: interval, relation: relation)
        )
      end

      def chart_metric(start_at:, end_at:, interval:, relation:)
        metric = SiteDownloads::SITE_METRIC.merge(
          name: Copy.t("history.downloads", default: Copy::STATS_DOWNLOADS),
          interval: interval,
          start_at: start_at,
          end_at: end_at
        )
        metric[:authorized_relation] = relation if relation
        metric
      end

      def chart_relation(context)
        relation = context.query_result&.relation || DownloadLog.none
        relation.respond_to?(:except) ? relation.except(:order) : relation
      end

      def chart_bounds(period_key, relation)
        window = DownloadLogsScreen.period_window(period_key)
        return [window.begin, window.end] if window

        finish = Time.current.end_of_day
        start = earliest_occurred_at(relation) || (finish - 1.day)
        start = [start, finish - chart_span_limit].max
        start = finish - 1.day if start >= finish
        [start, finish]
      end

      def earliest_occurred_at(relation)
        return unless relation.respond_to?(:minimum)

        relation.minimum(:occurred_at)
      end

      def chart_span_limit
        RecordingStudioMetrics.configuration.max_reporting_period - 1.day
      end
    end
  end
end
