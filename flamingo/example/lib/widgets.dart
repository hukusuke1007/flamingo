import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:pull_to_refresh_flutter3/pull_to_refresh_flutter3.dart';

const _indicator = SizedBox(
  height: 55,
  child: Center(child: CupertinoActivityIndicator()),
);

/// Pull to refresh and infinite loading for [child].
class PagingView extends StatelessWidget {
  const PagingView({
    required this.controller,
    required this.onRefresh,
    required this.onLoading,
    required this.child,
    super.key,
  });

  final RefreshController controller;
  final VoidCallback onRefresh;
  final VoidCallback onLoading;
  final Widget child;

  @override
  Widget build(BuildContext context) => SmartRefresher(
    controller: controller,
    enablePullUp: true,
    header: CustomHeader(
      builder: (context, mode) =>
          mode == RefreshStatus.idle ? const SizedBox.shrink() : _indicator,
    ),
    footer: CustomFooter(
      builder: (context, mode) =>
          mode == LoadStatus.idle ? const SizedBox.shrink() : _indicator,
    ),
    onRefresh: onRefresh,
    onLoading: onLoading,
    child: child,
  );
}
