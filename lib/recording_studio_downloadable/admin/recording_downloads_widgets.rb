# frozen_string_literal: true

module RecordingStudioDownloadable
  module Admin
    module RecordingDownloadsWidgets
      RECENT = RecordingStudioAdmin::Widget.new(RecordingDownloads::RECENT_WIDGET) do
        type :chart
        chart_type :line
        title { Copy.t("site.recent_title", default: Copy::SITE_RECENT_TITLE) }
        info { Copy.t("site.recent_info", default: Copy::SITE_RECENT_INFO) }
        change_good_when :up
        blast_radius :recording
        metadata do |context|
          { period_label: RecordingDownloads.period_label(context) }
        end
        value do |context|
          current, = RecordingDownloads.widget_ranges(context)
          RecordingDownloads.count_between(context, current)
        end
        change do |context|
          current, previous = RecordingDownloads.widget_ranges(context)
          RecordingDownloads.change_label(
            RecordingDownloads.count_between(context, current),
            RecordingDownloads.count_between(context, previous)
          )
        end
        series { |context| RecordingDownloads.widget_series(context) }
        chart_options({ stroke: { curve: "straight", width: 2 }, xaxis: { labels: { show: false } } })
        link_to { |context| RecordingDownloads.rollup_path(context) }
        link_label { Copy.t("site.open", default: Copy::SITE_OPEN) }
      end

      TOTAL = RecordingStudioAdmin::Widget.new(RecordingDownloads::TOTAL_WIDGET) do
        type :number
        title { Copy.t("site.all_time_title", default: Copy::SITE_ALL_TIME_TITLE) }
        hide_change
        hide_period
        blast_radius :recording
        value { |context| RecordingDownloads.all_time_count(context) }
        link_to { |context| RecordingDownloads.rollup_path(context, period: "all_time") }
        link_label { Copy.t("site.open", default: Copy::SITE_OPEN) }
      end

      TOP_ITEMS = RecordingStudioAdmin::Widget.new(RecordingDownloads::TOP_ITEMS_WIDGET) do
        type :list
        title { Copy.t("site.top_title", default: Copy::SITE_TOP_TITLE) }
        info { Copy.t("site.top_info", default: Copy::SITE_TOP_INFO) }
        hide_change
        blast_radius :recording
        metadata do |context|
          { period_label: RecordingDownloads.period_label(context) }
        end
        items { |context| RecordingDownloads.top_items(context) }
        link_to { |context| RecordingDownloads.rollup_path(context) }
        link_label { Copy.t("site.open", default: Copy::SITE_OPEN) }
      end

      ALL = [RECENT, TOTAL, TOP_ITEMS].freeze
    end
  end
end
