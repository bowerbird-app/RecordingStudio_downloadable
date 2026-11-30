# frozen_string_literal: true

module RecordingStudioDownloadable
  module Admin
    module SiteDownloadsWidgets
      RECENT = RecordingStudioAdmin::Widget.new(SiteDownloads::RECENT_WIDGET) do
        type :chart
        chart_type :line
        title { Copy.t("site.recent_title", default: Copy::SITE_RECENT_TITLE) }
        info { Copy.t("site.recent_info", default: Copy::SITE_RECENT_INFO) }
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
        series { |context| SiteDownloads.widget_series(context) }
        chart_options({ stroke: { curve: "straight", width: 2 }, xaxis: { labels: { show: false } } })
        link_to { |context| SiteDownloads.overview_path(context) }
        link_label { Copy.t("site.open", default: Copy::SITE_OPEN) }
      end

      TOTAL = RecordingStudioAdmin::Widget.new(SiteDownloads::TOTAL_WIDGET) do
        type :number
        title { Copy.t("site.all_time_title", default: Copy::SITE_ALL_TIME_TITLE) }
        hide_change
        hide_period
        blast_radius :site
        value { SiteDownloads.all_time_count }
        link_to { |context| SiteDownloads.overview_path(context, period: "all_time") }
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

      ALL = [RECENT, TOTAL, TOP_ITEMS].freeze
    end
  end
end
