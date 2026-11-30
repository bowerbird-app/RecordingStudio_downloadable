# frozen_string_literal: true

require_relative "site_downloads_catalog"
require_relative "site_downloads_series"

module RecordingStudioDownloadable
  module Admin
    # Site-wide download activity. The access recording is the admin root.
    # Item links use `item`, never `recording_id` (that param selects the
    # per-recording history anchor).
    module SiteDownloads
      RECENT_WIDGET = "site_downloads.recent"
      TOTAL_WIDGET = "site_downloads.total"
      TOP_ITEMS_WIDGET = "site_downloads.top_items"
      WIDGET_PERIOD = :last_4_weeks
      TOP_LIMIT = 5
      SITE_METRIC = { scope: :site, site_authorized: true, cache: false }.freeze

      extend SiteDownloadsCatalog
      extend SiteDownloadsSeries

      module_function

      def relation
        DownloadLog.includes(:recording, :actor, :root_recording)
      end

      def stamp_default_period!(context)
        params = context.params
        return unless params.respond_to?(:[]=)
        return if params[:period].present? || params["period"].present?

        params["period"] = DownloadLogsDeclaration::DEFAULT_PERIOD
      end

      def apply_period(relation, value, context)
        DownloadLogsScreen.apply_period(relation, value, context)
      end

      def period_label_for(context)
        DownloadLogsScreen.period_label_for(context)
      end

      def all_time_count
        DownloadLog.count
      end

      def count_between(range)
        scoped = DownloadLog.all
        scoped = scoped.where(occurred_at: range) if range
        scoped.count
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

      def overview_path(context, extra = {})
        path = context.admin_screen_path(SITE_SCREEN_KEY)
        query = { period: DownloadLogsDeclaration::DEFAULT_PERIOD }.merge(extra).compact
        return path if query.empty?

        "#{path}?#{query.to_query}"
      end

      def item_path(context, item_id)
        overview_path(context, item: item_id)
      end

      def top_items(context)
        current, = widget_ranges(context)
        rows = top_rows(current)
        names = item_names(rows.map(&:first))
        rows.map do |item_id, count|
          {
            text: names.fetch(item_id),
            trailing: count.to_s,
            href: item_path(context, item_id)
          }
        end
      end

      def top_rows(range)
        scoped = DownloadLog.all
        scoped = scoped.where(occurred_at: range) if range
        counts = scoped.group(:recording_id).order(Arel.sql("COUNT(*) DESC")).limit(TOP_LIMIT).count
        counts.sort_by { |_item_id, count| -count }
      end
    end
  end
end
