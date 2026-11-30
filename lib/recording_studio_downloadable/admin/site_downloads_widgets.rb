# frozen_string_literal: true

module RecordingStudioDownloadable
  module Admin
    module SiteDownloadsWidgets
      TOTAL = RecordingStudioAdmin::Widget.new(SiteDownloads::TOTAL_WIDGET) do
        type :number
        title { Copy.t("history.downloads", default: Copy::STATS_DOWNLOADS) }
        info { Copy.t("site.total_info", default: Copy::SITE_TOTAL_INFO) }
        change_good_when :up
        blast_radius :site
        metadata do |context|
          { period_label: SiteDownloads.period_label(context) }
        end
        value do |context|
          current, = SiteDownloads.widget_ranges(context)
          SiteDownloads.count_between(current)
        end
        change do |context|
          current, previous = SiteDownloads.widget_ranges(context)
          SiteDownloads.change_label(
            SiteDownloads.count_between(current),
            SiteDownloads.count_between(previous)
          )
        end
        link_to { |context| SiteDownloads.overview_path(context) }
        link_label { Copy.t("site.open", default: Copy::SITE_OPEN) }
      end

      OVER_TIME = RecordingStudioAdmin::Widget.new(SiteDownloads::OVER_TIME_WIDGET) do
        type :chart
        chart_type :line
        title { Copy.t("history.chart_title", default: Copy::CHART_TITLE) }
        hide_change
        hide_period
        blast_radius :site
        series { |context| SiteDownloads.widget_series(context) }
        chart_options({ stroke: { curve: "straight", width: 2 }, xaxis: { labels: { show: false } } })
        link_to { |context| SiteDownloads.overview_path(context) }
        link_label { Copy.t("site.open", default: Copy::SITE_OPEN) }
      end

      TOP_ITEMS = RecordingStudioAdmin::Widget.new(SiteDownloads::TOP_ITEMS_WIDGET) do
        type :list
        title { Copy.t("site.top_title", default: Copy::SITE_TOP_TITLE) }
        info { Copy.t("site.top_info", default: Copy::SITE_TOP_INFO) }
        hide_change
        blast_radius :site
        metadata do |context|
          { period_label: SiteDownloads.period_label(context) }
        end
        items { |context| SiteDownloads.top_items(context) }
        link_to { |context| SiteDownloads.overview_path(context) }
        link_label { Copy.t("site.open", default: Copy::SITE_OPEN) }
      end

      ALL = [TOTAL, OVER_TIME, TOP_ITEMS].freeze
    end
  end
end
