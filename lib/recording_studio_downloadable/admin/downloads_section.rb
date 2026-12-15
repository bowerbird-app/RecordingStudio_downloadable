# frozen_string_literal: true

require_relative "recording_downloads"
require_relative "recording_downloads_widgets"

module RecordingStudioDownloadable
  module Admin
    class DownloadsSection < RecordingStudioAdmin::Section
      key SECTION_KEY
      icon :arrow_down_tray
      title { Copy.t("history.section_title", default: Copy::SECTION_TITLE) }
      subtitle { Copy.t("history.section_subtitle", default: Copy::SECTION_SUBTITLE) }

      link :history,
           text: ->(_context) { Copy.t("history.title", default: Copy::HISTORY_TITLE) },
           url: ->(context) { context.scoped_screen_path(ROLLUP_SCREEN_KEY) },
           style: :primary

      widget RecordingDownloads::RECENT_WIDGET, params: { preset_key: RecordingDownloads::WIDGET_PERIOD }
      widget RecordingDownloads::TOTAL_WIDGET
      widget RecordingDownloads::TOP_ITEMS_WIDGET, params: { preset_key: RecordingDownloads::WIDGET_PERIOD }
    end
  end
end
