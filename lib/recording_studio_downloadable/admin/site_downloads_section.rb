# frozen_string_literal: true

module RecordingStudioDownloadable
  module Admin
    class SiteDownloadsSection < RecordingStudioAdmin::Section
      key SITE_SECTION_KEY
      icon :arrow_down_tray
      title { Copy.t("site.section_title", default: Copy::SITE_SECTION_TITLE) }
      subtitle { Copy.t("site.section_subtitle", default: Copy::SITE_SECTION_SUBTITLE) }
      blast_radius :site

      link :activity,
           text: ->(_context) { Copy.t("site.link", default: Copy::SITE_LINK) },
           url: ->(context) { context.admin_screen_path(SITE_SCREEN_KEY) },
           style: :primary

      widget SiteDownloads::TOTAL_WIDGET, params: { preset_key: SiteDownloads::WIDGET_PERIOD }
      widget SiteDownloads::OVER_TIME_WIDGET, params: { preset_key: SiteDownloads::WIDGET_PERIOD }
      widget SiteDownloads::TOP_ITEMS_WIDGET, params: { preset_key: SiteDownloads::WIDGET_PERIOD }
    end
  end
end
