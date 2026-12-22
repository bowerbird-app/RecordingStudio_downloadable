# frozen_string_literal: true

# This migration comes from recording_studio_notifications (originally 20260715000000)
class AddClearedAtToRecordingStudioNotificationsNotifications < ActiveRecord::Migration[8.1]
  def change
    add_column :recording_studio_notifications_notifications, :cleared_at, :datetime
  end
end
