# frozen_string_literal: true

module RecordingStudioDownloadable
  module Admin
    class SiteDownloadLogsScreen < RecordingStudioAdmin::Screen
      key SITE_SCREEN_KEY
      icon :arrow_down_tray
      title { Copy.t("site.screen_title", default: Copy::SITE_SCREEN_TITLE) }
      subtitle { Copy.t("site.screen_subtitle", default: Copy::SITE_SCREEN_SUBTITLE) }
      blast_radius :site

      query do |context|
        SiteDownloads.stamp_default_period!(context)
        SiteDownloads.relation
      end

      filter_presentation :inline
      filter :period, values: DownloadLogsDeclaration::PERIOD_KEYS, apply: lambda { |relation, value, context|
        SiteDownloads.apply_period(relation, value, context)
      }
      filter :group_by, values: %i[day week month], default: :week
      filter :person, label: -> { Copy.t("history.who", default: Copy::WHO_FILTER) },
                      options: -> { SiteDownloads.person_choices },
                      apply: lambda { |relation, value, context|
                        SiteDownloads.apply_person(relation, value, context)
                      }
      filter :workspace, label: -> { Copy.t("site.workspace", default: Copy::SITE_WORKSPACE) },
                         options: -> { SiteDownloads.workspace_choices },
                         apply: lambda { |relation, value, context|
                           SiteDownloads.apply_workspace(relation, value, context)
                         }
      # `action` is a Rails routing param, so the query key is download_action.
      filter :download_action, label: -> { Copy.t("site.action", default: Copy::SITE_ACTION) },
                               options: -> { SiteDownloads.action_choices },
                               apply: lambda { |relation, value, context|
                                 SiteDownloads.apply_action(relation, value, context)
                               }
      filter :kind, label: -> { Copy.t("history.kind", default: Copy::KIND_FILTER) },
                    options: -> { SiteDownloads.kind_choices },
                    apply: lambda { |relation, value, context|
                      SiteDownloads.apply_kind(relation, value, context)
                    }
      filter :item, label: -> { Copy.t("site.item", default: Copy::SITE_ITEM) },
                    options: -> { SiteDownloads.item_choices },
                    apply: lambda { |relation, value, context|
                      SiteDownloads.apply_item(relation, value, context)
                    }

      summary do
        label { Copy.t("history.downloads", default: Copy::STATS_DOWNLOADS) }
        period_label { |context| SiteDownloads.period_label_for(context) }
      end

      chart do
        title { Copy.t("history.chart_title", default: Copy::CHART_TITLE) }
        type :line
        series { |context| SiteDownloads.screen_series(context) }
        options({ stroke: { curve: "straight", width: 2 } })
      end

      table do
        title Copy.t("site.table_title", default: Copy::SITE_TABLE_TITLE)
        column :occurred_at, title: "When"
        column :who, title: "Who", sortable: false, value: ->(row, _context) { row.person_label }
        column :what, title: Copy.t("history.what", default: Copy::WHAT_COLUMN), sortable: false,
                      value: ->(row, _context) { SiteDownloads.item_label(row) }
        column :workspace, title: Copy.t("site.workspace", default: Copy::SITE_WORKSPACE), sortable: false,
                           value: ->(row, _context) { SiteDownloads.workspace_label(row) }
        default_columns :occurred_at, :who, :what, :workspace
        default_sort :occurred_at, direction: :desc
        paginate per_page: 20
      end
    end
  end
end
