import 'package:flutter/material.dart';

/// Named entry in [AppIcons.catalog] for style-guide galleries.
class AppIconSpec {
  const AppIconSpec(this.name, this.data);

  final String name;
  final IconData data;
}

/// Curated Material icons for Zylvani product UI.
///
/// Prefer [AppIcons] over raw [Icons] so the allowed set stays explicit and
/// every glyph is pinned via [catalog] for Flutter web release icon
/// tree-shaking. When adding an icon, add both a named const and a [catalog]
/// entry.
abstract final class AppIcons {
  static const add = Icons.add;
  static const altRouteOutlined = Icons.alt_route_outlined;
  static const appsOutlined = Icons.apps_outlined;
  static const arrowBack = Icons.arrow_back;
  static const arrowDownward = Icons.arrow_downward;
  static const arrowUpward = Icons.arrow_upward;
  static const arrowRightAlt = Icons.arrow_right_alt;
  static const keyboardCommandKey = Icons.keyboard_command_key;
  static const keyboardReturn = Icons.keyboard_return;
  static const autorenew = Icons.autorenew;
  static const blockOutlined = Icons.block_outlined;
  static const bolt = Icons.bolt;
  static const boltOutlined = Icons.bolt_outlined;
  static const brightnessAuto = Icons.brightness_auto;
  static const bugReportOutlined = Icons.bug_report_outlined;
  static const calendarToday = Icons.calendar_today;
  static const campaignOutlined = Icons.campaign_outlined;
  static const chatBubbleOutline = Icons.chat_bubble_outline;
  static const check = Icons.check;
  static const checkCircleOutline = Icons.check_circle_outline;
  static const chevronLeft = Icons.chevron_left;
  static const chevronRight = Icons.chevron_right;
  static const circleOutlined = Icons.circle_outlined;
  static const close = Icons.close;
  static const code = Icons.code;
  static const copy = Icons.copy;
  static const copyAllOutlined = Icons.copy_all_outlined;
  static const copyOutlined = Icons.copy_outlined;
  static const creditCardOutlined = Icons.credit_card_outlined;
  static const dashboardOutlined = Icons.dashboard_outlined;
  static const descriptionOutlined = Icons.description_outlined;
  static const dnsOutlined = Icons.dns_outlined;
  static const diamondOutlined = Icons.diamond_outlined;
  static const drawOutlined = Icons.draw_outlined;
  static const dragIndicator = Icons.drag_indicator;
  static const darkMode = Icons.dark_mode_outlined;
  static const deleteOutline = Icons.delete_outline;
  static const desktopWindowsOutlined = Icons.desktop_windows_outlined;
  static const downloadOutlined = Icons.download_outlined;
  static const editOutlined = Icons.edit_outlined;
  static const emailOutlined = Icons.email_outlined;
  static const errorOutline = Icons.error_outline;
  static const expandMore = Icons.expand_more;
  static const exploreOutlined = Icons.explore_outlined;
  static const flashOnOutlined = Icons.flash_on_outlined;
  static const formatAlignCenter = Icons.format_align_center;
  static const formatAlignLeft = Icons.format_align_left;
  static const formatAlignRight = Icons.format_align_right;
  static const formatListBulleted = Icons.format_list_bulleted;
  static const flagOutlined = Icons.flag_outlined;
  static const fullscreen = Icons.fullscreen;
  static const fullscreenExit = Icons.fullscreen_exit;
  static const folderOutlined = Icons.folder_outlined;
  static const groupOutlined = Icons.group_outlined;
  static const horizontalRule = Icons.horizontal_rule;
  static const hourglassEmpty = Icons.hourglass_empty;
  static const hubOutlined = Icons.hub_outlined;
  static const inboxOutlined = Icons.inbox_outlined;
  static const infoOutline = Icons.info_outline;
  static const insightsOutlined = Icons.insights_outlined;
  static const keyOutlined = Icons.key_outlined;
  static const layersOutlined = Icons.layers_outlined;
  static const lightMode = Icons.light_mode_outlined;
  static const link = Icons.link;
  static const linkOff = Icons.link_off;
  static const visibility = Icons.visibility_outlined;
  static const visibilityOff = Icons.visibility_off_outlined;
  static const lockOutline = Icons.lock_outline;
  static const logout = Icons.logout;
  static const menu = Icons.menu;
  static const moreHoriz = Icons.more_horiz;
  static const nearMeOutlined = Icons.near_me_outlined;
  static const notes = Icons.notes;
  static const notificationsActiveOutlined =
      Icons.notifications_active_outlined;
  static const notificationsNoneOutlined = Icons.notifications_none_outlined;
  static const notificationsOutlined = Icons.notifications_outlined;
  static const openInBrowser = Icons.open_in_browser;
  static const openInNew = Icons.open_in_new;
  static const paletteOutlined = Icons.palette_outlined;
  static const panToolOutlined = Icons.pan_tool_outlined;
  static const personAddOutlined = Icons.person_add_outlined;
  static const personOutlined = Icons.person_outline;
  static const playCircleOutline = Icons.play_circle_outline;
  static const playDisabledOutlined = Icons.play_disabled_outlined;
  static const publicOffOutlined = Icons.public_off_outlined;
  static const publicOutlined = Icons.public_outlined;
  static const rectangleOutlined = Icons.rectangle_outlined;
  static const redo = Icons.redo;
  static const refresh = Icons.refresh;
  static const schedule = Icons.schedule;
  static const scienceOutlined = Icons.science_outlined;
  static const search = Icons.search;
  static const sellOutlined = Icons.sell_outlined;
  static const send = Icons.send;
  static const settingsOutlined = Icons.settings_outlined;
  static const speedOutlined = Icons.speed_outlined;
  static const storageOutlined = Icons.storage_outlined;
  static const tableChartOutlined = Icons.table_chart_outlined;
  static const stop = Icons.stop;
  static const tag = Icons.tag;
  static const thumbDownOutlined = Icons.thumb_down_outlined;
  static const thumbUpOutlined = Icons.thumb_up_outlined;
  static const tune = Icons.tune;
  static const tuneOutlined = Icons.tune_outlined;
  static const unfoldLess = Icons.unfold_less;
  static const undo = Icons.undo;
  static const unfoldMore = Icons.unfold_more;
  static const viewSidebar = Icons.view_sidebar;
  static const viewSidebarOutlined = Icons.view_sidebar_outlined;
  static const waterfallChartOutlined = Icons.waterfall_chart;
  static const warningAmberOutlined = Icons.warning_amber_outlined;
  static const webhookOutlined = Icons.webhook_outlined;
  static const whatshotOutlined = Icons.whatshot_outlined;
  static const homeOutlined = Icons.home_outlined;
  static const sort = Icons.swap_vert;
  static const spaceDashboardOutlined = Icons.space_dashboard_outlined;
  static const barChartOutlined = Icons.bar_chart_outlined;
  static const rocketLaunchOutlined = Icons.rocket_launch_outlined;
  static const memoryOutlined = Icons.memory_outlined;
  static const monitorHeartOutlined = Icons.monitor_heart_outlined;
  static const folderCopyOutlined = Icons.folder_copy_outlined;
  static const powerOutlined = Icons.power_outlined;
  static const autoAwesomeOutlined = Icons.auto_awesome_outlined;
  static const accountCircleOutlined = Icons.account_circle_outlined;
  static const queryStatsOutlined = Icons.query_stats_outlined;
  static const accountTreeOutlined = Icons.account_tree_outlined;
  static const timelineOutlined = Icons.timeline_outlined;
  static const tableRowsOutlined = Icons.table_rows_outlined;
  static const filterAltOutlined = Icons.filter_alt_outlined;
  static const schemaOutlined = Icons.schema_outlined;
  static const gridViewOutlined = Icons.grid_view_outlined;

  /// Every curated Material icon. Rendered by the style guide so release web
  /// icon tree-shaking keeps these glyphs in the subset font.
  static const catalog = <AppIconSpec>[
    AppIconSpec('add', add),
    AppIconSpec('altRouteOutlined', altRouteOutlined),
    AppIconSpec('appsOutlined', appsOutlined),
    AppIconSpec('arrowBack', arrowBack),
    AppIconSpec('arrowRightAlt', arrowRightAlt),
    AppIconSpec('autorenew', autorenew),
    AppIconSpec('blockOutlined', blockOutlined),
    AppIconSpec('bolt', bolt),
    AppIconSpec('boltOutlined', boltOutlined),
    AppIconSpec('brightnessAuto', brightnessAuto),
    AppIconSpec('bugReportOutlined', bugReportOutlined),
    AppIconSpec('calendarToday', calendarToday),
    AppIconSpec('campaignOutlined', campaignOutlined),
    AppIconSpec('chatBubbleOutline', chatBubbleOutline),
    AppIconSpec('check', check),
    AppIconSpec('checkCircleOutline', checkCircleOutline),
    AppIconSpec('chevronLeft', chevronLeft),
    AppIconSpec('chevronRight', chevronRight),
    AppIconSpec('circleOutlined', circleOutlined),
    AppIconSpec('close', close),
    AppIconSpec('code', code),
    AppIconSpec('copy', copy),
    AppIconSpec('copyAllOutlined', copyAllOutlined),
    AppIconSpec('copyOutlined', copyOutlined),
    AppIconSpec('creditCardOutlined', creditCardOutlined),
    AppIconSpec('dashboardOutlined', dashboardOutlined),
    AppIconSpec('descriptionOutlined', descriptionOutlined),
    AppIconSpec('diamondOutlined', diamondOutlined),
    AppIconSpec('drawOutlined', drawOutlined),
    AppIconSpec('darkMode', darkMode),
    AppIconSpec('deleteOutline', deleteOutline),
    AppIconSpec('desktopWindowsOutlined', desktopWindowsOutlined),
    AppIconSpec('downloadOutlined', downloadOutlined),
    AppIconSpec('editOutlined', editOutlined),
    AppIconSpec('emailOutlined', emailOutlined),
    AppIconSpec('errorOutline', errorOutline),
    AppIconSpec('expandMore', expandMore),
    AppIconSpec('exploreOutlined', exploreOutlined),
    AppIconSpec('arrowUpward', arrowUpward),
    AppIconSpec('arrowDownward', arrowDownward),
    AppIconSpec('keyboardCommandKey', keyboardCommandKey),
    AppIconSpec('keyboardReturn', keyboardReturn),
    AppIconSpec('dragIndicator', dragIndicator),
    AppIconSpec('flashOnOutlined', flashOnOutlined),
    AppIconSpec('formatAlignCenter', formatAlignCenter),
    AppIconSpec('formatAlignLeft', formatAlignLeft),
    AppIconSpec('formatAlignRight', formatAlignRight),
    AppIconSpec('formatListBulleted', formatListBulleted),
    AppIconSpec('flagOutlined', flagOutlined),
    AppIconSpec('fullscreen', fullscreen),
    AppIconSpec('fullscreenExit', fullscreenExit),
    AppIconSpec('folderOutlined', folderOutlined),
    AppIconSpec('groupOutlined', groupOutlined),
    AppIconSpec('horizontalRule', horizontalRule),
    AppIconSpec('hourglassEmpty', hourglassEmpty),
    AppIconSpec('hubOutlined', hubOutlined),
    AppIconSpec('inboxOutlined', inboxOutlined),
    AppIconSpec('infoOutline', infoOutline),
    AppIconSpec('insightsOutlined', insightsOutlined),
    AppIconSpec('keyOutlined', keyOutlined),
    AppIconSpec('layersOutlined', layersOutlined),
    AppIconSpec('lightMode', lightMode),
    AppIconSpec('link', link),
    AppIconSpec('linkOff', linkOff),
    AppIconSpec('visibility', visibility),
    AppIconSpec('visibilityOff', visibilityOff),
    AppIconSpec('lockOutline', lockOutline),
    AppIconSpec('logout', logout),
    AppIconSpec('menu', menu),
    AppIconSpec('moreHoriz', moreHoriz),
    AppIconSpec('nearMeOutlined', nearMeOutlined),
    AppIconSpec('notes', notes),
    AppIconSpec('notificationsActiveOutlined', notificationsActiveOutlined),
    AppIconSpec('notificationsNoneOutlined', notificationsNoneOutlined),
    AppIconSpec('notificationsOutlined', notificationsOutlined),
    AppIconSpec('openInBrowser', openInBrowser),
    AppIconSpec('openInNew', openInNew),
    AppIconSpec('paletteOutlined', paletteOutlined),
    AppIconSpec('panToolOutlined', panToolOutlined),
    AppIconSpec('personAddOutlined', personAddOutlined),
    AppIconSpec('personOutlined', personOutlined),
    AppIconSpec('playCircleOutline', playCircleOutline),
    AppIconSpec('playDisabledOutlined', playDisabledOutlined),
    AppIconSpec('publicOffOutlined', publicOffOutlined),
    AppIconSpec('publicOutlined', publicOutlined),
    AppIconSpec('rectangleOutlined', rectangleOutlined),
    AppIconSpec('redo', redo),
    AppIconSpec('refresh', refresh),
    AppIconSpec('schedule', schedule),
    AppIconSpec('scienceOutlined', scienceOutlined),
    AppIconSpec('search', search),
    AppIconSpec('sellOutlined', sellOutlined),
    AppIconSpec('send', send),
    AppIconSpec('settingsOutlined', settingsOutlined),
    AppIconSpec('speedOutlined', speedOutlined),
    AppIconSpec('storageOutlined', storageOutlined),
    AppIconSpec('tableChartOutlined', tableChartOutlined),
    AppIconSpec('stop', stop),
    AppIconSpec('tag', tag),
    AppIconSpec('thumbDownOutlined', thumbDownOutlined),
    AppIconSpec('thumbUpOutlined', thumbUpOutlined),
    AppIconSpec('tune', tune),
    AppIconSpec('tuneOutlined', tuneOutlined),
    AppIconSpec('unfoldLess', unfoldLess),
    AppIconSpec('undo', undo),
    AppIconSpec('unfoldMore', unfoldMore),
    AppIconSpec('viewSidebar', viewSidebar),
    AppIconSpec('viewSidebarOutlined', viewSidebarOutlined),
    AppIconSpec('waterfallChartOutlined', waterfallChartOutlined),
    AppIconSpec('warningAmberOutlined', warningAmberOutlined),
    AppIconSpec('webhookOutlined', webhookOutlined),
    AppIconSpec('whatshotOutlined', whatshotOutlined),
    AppIconSpec('homeOutlined', homeOutlined),
    AppIconSpec('sort', sort),
    AppIconSpec('spaceDashboardOutlined', spaceDashboardOutlined),
    AppIconSpec('barChartOutlined', barChartOutlined),
    AppIconSpec('rocketLaunchOutlined', rocketLaunchOutlined),
    AppIconSpec('memoryOutlined', memoryOutlined),
    AppIconSpec('monitorHeartOutlined', monitorHeartOutlined),
    AppIconSpec('folderCopyOutlined', folderCopyOutlined),
    AppIconSpec('powerOutlined', powerOutlined),
    AppIconSpec('autoAwesomeOutlined', autoAwesomeOutlined),
    AppIconSpec('accountCircleOutlined', accountCircleOutlined),
    AppIconSpec('queryStatsOutlined', queryStatsOutlined),
    AppIconSpec('accountTreeOutlined', accountTreeOutlined),
    AppIconSpec('timelineOutlined', timelineOutlined),
    AppIconSpec('tableRowsOutlined', tableRowsOutlined),
    AppIconSpec('filterAltOutlined', filterAltOutlined),
    AppIconSpec('schemaOutlined', schemaOutlined),
    AppIconSpec('gridViewOutlined', gridViewOutlined),
  ];
}
