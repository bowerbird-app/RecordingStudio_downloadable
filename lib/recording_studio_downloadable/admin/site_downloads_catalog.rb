# frozen_string_literal: true

module RecordingStudioDownloadable
  module Admin
    # Filter choices and row labels for the site download overview.
    module SiteDownloadsCatalog
      def workspace_label(log)
        log.root_recording&.name.presence || unknown_item
      end

      def item_label(log)
        DownloadLogsScreen.item_label(log)
      end

      def workspace_choices
        labeled_recordings(DownloadLog.where.not(root_recording_id: nil).distinct.pluck(:root_recording_id))
      end

      def item_choices
        labeled_recordings(DownloadLog.distinct.pluck(:recording_id))
      end

      def action_choices
        DownloadLog.distinct.order(:action).pluck(:action).map do |action|
          { value: action, label: action }
        end
      end

      def kind_choices
        types = RecordingStudio::Recording.where(id: DownloadLog.select(:recording_id)).distinct.pluck(:recordable_type)
        types.compact.sort.map { |type_name| { value: type_name, label: type_label(type_name) } }
      end

      def person_choices
        labels = []
        labels << "anonymous" if DownloadLog.exists?(actor_id: nil)
        actor_pairs.each { |type, id| labels << person_label_for(type, id) }
        labels.compact.uniq
      end

      def apply_person(scoped, value, _context)
        return scoped.where(actor_id: nil) if value.to_s == "anonymous"

        match = actor_pairs.find { |type, id| person_label_for(type, id) == value.to_s }
        return scoped.none unless match

        scoped.where(actor_type: match[0], actor_id: match[1])
      end

      def apply_workspace(scoped, value, _context)
        scoped.where(root_recording_id: value)
      end

      def apply_action(scoped, value, _context)
        scoped.where(action: value.to_s)
      end

      def apply_kind(scoped, value, _context)
        ids = RecordingStudio::Recording.where(recordable_type: value.to_s).select(:id)
        scoped.where(recording_id: ids)
      end

      def apply_item(scoped, value, _context)
        scoped.where(recording_id: value)
      end

      def labeled_recordings(ids)
        RecordingStudio::Recording.where(id: ids.compact).filter_map do |recording|
          { value: recording.id, label: recording.name.presence || unknown_item }
        end
      end

      def item_names(ids)
        labels = RecordingStudio::Recording.where(id: ids).to_h do |recording|
          [recording.id, recording.name.presence || unknown_item]
        end
        ids.to_h { |id| [id, labels[id] || unknown_item] }
      end

      def unknown_item
        Copy.t("history.unknown_item", default: Copy::UNKNOWN_ITEM)
      end

      def type_label(type_name)
        declaration = RecordingStudio.recordable_declaration_for(type_name)
        declaration&.label.presence || type_name.to_s.underscore.humanize
      end

      def actor_pairs
        DownloadLog.identified.distinct.pluck(:actor_type, :actor_id)
      end

      def person_label_for(type, id)
        actor = find_actor(type, id)
        name = actor.try(:name).presence || actor.try(:email).presence
        name.presence || Copy.t("history.someone", default: Copy::SOMEONE)
      end

      def find_actor(type, id)
        return if type.blank? || id.blank?

        klass = type.safe_constantize
        return unless klass.respond_to?(:find_by)

        klass.find_by(id: id)
      rescue NameError
        nil
      end
    end
  end
end
