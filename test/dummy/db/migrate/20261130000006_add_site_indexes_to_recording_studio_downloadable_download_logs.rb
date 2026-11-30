# frozen_string_literal: true

class AddSiteIndexesToRecordingStudioDownloadableDownloadLogs < ActiveRecord::Migration[8.1]
  TABLE = :recording_studio_downloadable_download_logs

  def change
    add_index TABLE, :occurred_at, name: "index_rs_download_logs_on_occurred_at"
    add_index TABLE, %i[occurred_at recording_id],
              name: "index_rs_download_logs_on_occurred_at_and_recording"
  end
end
