import 'package:material_ui/material_ui.dart';

import '../../core/Fondazione/BrandProfile/Brand.dart';
import '../../core/Fondazione/BrandProfile/StoredBrand.dart';
import '../../ports/inbound/DeleteBrandInputPort.dart';
import '../../ports/inbound/DestroyAllDataInputPort.dart';
import '../../ports/inbound/ListAccountPagesInputPort.dart';
import '../../ports/inbound/ListBrandsInputPort.dart';
import '../../ports/inbound/MetaOAuthInputPort.dart';
import '../../ports/inbound/RefreshSocialPostsInputPort.dart';
import '../../ports/inbound/SaveBrandInputPort.dart';
import 'HomePage.dart';
import 'LiquidGlass.dart';
import 'WizardPage.dart';

/// Widget radice dell'applicazione AdsZero.
class AdsZeroApp extends StatelessWidget {
  const AdsZeroApp({
    super.key,
    required this.navigatorKey,
    required this.listBrands,
    required this.saveBrand,
    required this.deleteBrand,
    required this.destroyAllData,
    required this.listAccountPages,
    required this.metaOAuth,
    required this.refreshSocialPosts,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final ListBrandsInputPort listBrands;
  final SaveBrandInputPort saveBrand;
  final DeleteBrandInputPort deleteBrand;
  final DestroyAllDataInputPort destroyAllData;
  final ListAccountPagesInputPort listAccountPages;
  final MetaOAuthInputPort metaOAuth;
  final RefreshSocialPostsInputPort refreshSocialPosts;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AdsZero',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: LiquidGlassTheme.light(),
      home: _BrandHost(
        listBrands: listBrands,
        saveBrand: saveBrand,
        deleteBrand: deleteBrand,
        destroyAllData: destroyAllData,
        listAccountPages: listAccountPages,
        metaOAuth: metaOAuth,
        refreshSocialPosts: refreshSocialPosts,
      ),
    );
  }
}

class _BrandHost extends StatefulWidget {
  const _BrandHost({
    required this.listBrands,
    required this.saveBrand,
    required this.deleteBrand,
    required this.destroyAllData,
    required this.listAccountPages,
    required this.metaOAuth,
    required this.refreshSocialPosts,
  });

  final ListBrandsInputPort listBrands;
  final SaveBrandInputPort saveBrand;
  final DeleteBrandInputPort deleteBrand;
  final DestroyAllDataInputPort destroyAllData;
  final ListAccountPagesInputPort listAccountPages;
  final MetaOAuthInputPort metaOAuth;
  final RefreshSocialPostsInputPort refreshSocialPosts;

  @override
  State<_BrandHost> createState() => _BrandHostState();
}

class _BrandHostState extends State<_BrandHost> {
  bool _loading = true;
  bool _hasBrands = false;
  List<StoredBrand> _brands = const <StoredBrand>[];
  Object? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final List<StoredBrand> brands = await widget.listBrands.listBrands();
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _hasBrands = brands.isNotEmpty;
        _brands = brands;
        _error = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  void _onBrandCreated(Brand brand) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Brand "${brand.name}" configurato con successo.'),
        ),
      );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: LiquidBackdrop(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (_error != null) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: LiquidBackdrop(
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: GlassCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.error_outline,
                        size: 48,
                        color: Color(0xFFBA1A1A),
                      ),
                      const SizedBox(height: 16),
                      const Text('Impossibile leggere l\'indice dei brand.'),
                      const SizedBox(height: 16),
                      GradientPillButton(
                        onPressed: () {
                          setState(() => _loading = true);
                          _refresh();
                        },
                        label: 'Riprova',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (!_hasBrands) {
      return Wizard(
        saveBrand: widget.saveBrand,
        listAccountPages: widget.listAccountPages,
        metaOAuth: widget.metaOAuth,
        refreshSocialPosts: widget.refreshSocialPosts,
        onCompleted: _onBrandCreated,
      );
    }
    return Home(
      listBrands: widget.listBrands,
      saveBrand: widget.saveBrand,
      deleteBrand: widget.deleteBrand,
      destroyAllData: widget.destroyAllData,
      listAccountPages: widget.listAccountPages,
      metaOAuth: widget.metaOAuth,
      refreshSocialPosts: widget.refreshSocialPosts,
      initialBrands: _brands,
      onIndexChanged: _refresh,
    );
  }
}
