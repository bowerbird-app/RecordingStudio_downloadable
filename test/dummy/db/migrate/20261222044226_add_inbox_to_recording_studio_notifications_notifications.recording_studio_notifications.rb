# frozen_string_literal: true

# This migration comes from recording_studio_notifications (originally 20261017090000)
class AddInboxToRecordingStudioNotificationsNotifications < ActiveRecord::Migration[8.1]
  def change
    add_column :recording_studio_notifications_notifications, :inbox, :boolean, null: false, default: true
  end
end
