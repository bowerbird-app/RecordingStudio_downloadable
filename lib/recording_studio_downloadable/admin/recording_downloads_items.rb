# frozen_string_literal: true

module RecordingStudioDownloadable
  module Admin
    # Top items for one access recording. Names stay inside the kept subtree
    # and inside the recordings this actor can view.
    module RecordingDownloadsItems
      def top_items(context)
        return [] unless allowed?(context)

        rows = ranked_rows(context)
        names = item_names(rows.map(&:first))
        rows.map { |item_id, count| list_item(context, names.fetch(item_id), count) }
      end

      def ranked_rows(context)
        current, = widget_ranges(context)
        ids = visible_ids(context)
        return [] if ids.empty?

        grouped_counts(ids, current).sort_by { |_id, count| -count }.first(RecordingDownloads::TOP_LIMIT)
      end

      def grouped_counts(ids, range)
        scoped = DownloadLog.where(recording_id: ids)
        scoped = scoped.where(occurred_at: range) if range
        scoped.group(:recording_id).count
      end

      def visible_ids(context)
        ids = subtree_ids(context).map(&:to_s)
        return [] if ids.empty? || !view_ids_supported?

        ids & authorized_ids(context).pluck(:id).map(&:to_s)
      end

      def view_ids_supported?
        defined?(RecordingStudioAccessible) &&
          RecordingStudioAccessible.authorized_recording_ids_supported?
      end

      def authorized_ids(context)
        RecordingStudioAccessible.authorized_recording_ids(
          actor: context.current_actor,
          root: context.access_recording,
          role: :view
        )
      end

      def item_names(ids)
        labels = name_labels(ids)
        ids.to_h { |id| [id, labels[id.to_s] || unknown_item] }
      end

      def name_labels(ids)
        RecordingStudio::Recording.where(id: ids).to_h do |recording|
          [recording.id.to_s, item_name(recording)]
        end
      end

      def item_name(recording)
        recording.name.presence || unknown_item
      end

      def unknown_item
        Copy.t("history.unknown_item", default: Copy::UNKNOWN_ITEM)
      end

      def list_item(context, text, count)
        { text: text, trailing: count.to_s, href: rollup_path(context) }
      end
    end
  end
end
