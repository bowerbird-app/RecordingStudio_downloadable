# frozen_string_literal: true

module RecordingStudioDownloadable
  class NotifyDownloadJob < ApplicationJob
    def perform(download_log_id)
      Notifications.deliver!(download_log_id)
    end
  end
end
