/// Shared list-page copy. Pages compose [couldNotLoad] with the page name.
abstract final class ListCopy {
  static const endOfWindow = 'End of this window';
  static const tryAgain = 'Try again';
  static const noAccessTitle = 'No access.';
  static const noAccessBody = 'You do not have access to this project.';

  static String couldNotLoad(String page) => 'Couldn’t load $page.';
}
