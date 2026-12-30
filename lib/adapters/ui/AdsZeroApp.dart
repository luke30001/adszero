import 'package:material_ui/material_ui.dart';

import '../../core/Fondazione/BrandProfile/Brand.dart';
import '../../core/Fondazione/BrandProfile/StoredBrand.dart';
import '../../core/ProduzioneInvio/Creation/CreativeChatAgent.dart';
import '../../core/ProduzioneInvio/Creation/CreativeContentGenerator.dart';
import '../../core/ProduzioneInvio/Creation/PromptIdeasGenerator.dart';
import '../../ports/inbound/AcceptReputationRisksInputPort.dart';
import '../../ports/inbound/AnalyzeReputationRisksInputPort.dart';
import '../../ports/inbound/CreationDraftsInputPort.dart';
import '../../ports/inbound/DeleteBrandInputPort.dart';
import '../../ports/inbound/DestroyAllDataInputPort.dart';
import '../../ports/inbound/FixReputationRisksInputPort.dart';
import '../../ports/inbound/GenerateCreativeImageInputPort.dart';
import '../../ports/inbound/ListAccountPagesInputPort.dart';
import '../../ports/inbound/ListBrandsInputPort.dart';
import '../../ports/inbound/LoadAppSettingsInputPort.dart';
import '../../ports/inbound/MetaOAuthInputPort.dart';
import '../../ports/inbound/PublishSocialPostInputPort.dart';
import '../../ports/inbound/RefreshSocialPostsInputPort.dart';
import '../../ports/inbound/SaveAppSettingsInputPort.dart';
import '../../ports/inbound/SaveBrandInputPort.dart';
import '../../ports/inbound/TestOpenRouterKeyInputPort.dart';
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
    required this.loadSettings,
    required this.saveSettings,
    this.testOpenRouterKey,
    this.analyzeReputationRisks,
    this.acceptReputationRisks,
    this.fixReputationRisks,
    this.publishPost,
    this.creativeChatAgent,
    this.creativeContentGenerator,
    this.promptIdeasGenerator,
    this.generateCreativeImage,
    this.creationDrafts,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final ListBrandsInputPort listBrands;
  final SaveBrandInputPort saveBrand;
  final DeleteBrandInputPort deleteBrand;
  final DestroyAllDataInputPort destroyAllData;
  final ListAccountPagesInputPort listAccountPages;
  final MetaOAuthInputPort metaOAuth;
  final RefreshSocialPostsInputPort refreshSocialPosts;
  final LoadAppSettingsInputPort loadSettings;
  final SaveAppSettingsInputPort saveSettings;
  final TestOpenRouterKeyInputPort? testOpenRouterKey;
  final AnalyzeReputationRisksInputPort? analyzeReputationRisks;
  final AcceptReputationRisksInputPort? acceptReputationRisks;
  final FixReputationRisksInputPort? fixReputationRisks;
  final PublishSocialPostInputPort? publishPost;
  final CreativeChatAgent? creativeChatAgent;
  final CreativeContentGenerator? creativeContentGenerator;
  final PromptIdeasGenerator? promptIdeasGenerator;
  final GenerateCreativeImageInputPort? generateCreativeImage;
  final CreationDraftsInputPort? creationDrafts;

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
        loadSettings: loadSettings,
        saveSettings: saveSettings,
        testOpenRouterKey: testOpenRouterKey,
        analyzeReputationRisks: analyzeReputationRisks,
        acceptReputationRisks: acceptReputationRisks,
        fixReputationRisks: fixReputationRisks,
        publishPost: publishPost,
        creativeChatAgent: creativeChatAgent,
        creativeContentGenerator: creativeContentGenerator,
        promptIdeasGenerator: promptIdeasGenerator,
        generateCreativeImage: generateCreativeImage,
        creationDrafts: creationDrafts,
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
    required this.loadSettings,
    required this.saveSettings,
    this.testOpenRouterKey,
    this.analyzeReputationRisks,
    this.acceptReputationRisks,
    this.fixReputationRisks,
    this.publishPost,
    this.creativeChatAgent,
    this.creativeContentGenerator,
    this.promptIdeasGenerator,
    this.generateCreativeImage,
    this.creationDrafts,
  });

  final ListBrandsInputPort listBrands;
  final SaveBrandInputPort saveBrand;
  final DeleteBrandInputPort deleteBrand;
  final DestroyAllDataInputPort destroyAllData;
  final ListAccountPagesInputPort listAccountPages;
  final MetaOAuthInputPort metaOAuth;
  final RefreshSocialPostsInputPort refreshSocialPosts;
  final LoadAppSettingsInputPort loadSettings;
  final SaveAppSettingsInputPort saveSettings;
  final TestOpenRouterKeyInputPort? testOpenRouterKey;
  final AnalyzeReputationRisksInputPort? analyzeReputationRisks;
  final AcceptReputationRisksInputPort? acceptReputationRisks;
  final FixReputationRisksInputPort? fixReputationRisks;
  final PublishSocialPostInputPort? publishPost;
  final CreativeChatAgent? creativeChatAgent;
  final CreativeContentGenerator? creativeContentGenerator;
  final PromptIdeasGenerator? promptIdeasGenerator;
  final GenerateCreativeImageInputPort? generateCreativeImage;
  final CreationDraftsInputPort? creationDrafts;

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
        body: LiquidBackdrop(child: Center(child: CircularProgressIndicator())),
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
        loadSettings: widget.loadSettings,
        saveSettings: widget.saveSettings,
        testOpenRouterKey: widget.testOpenRouterKey,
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
      loadSettings: widget.loadSettings,
      saveSettings: widget.saveSettings,
      initialBrands: _brands,
      onIndexChanged: _refresh,
      testOpenRouterKey: widget.testOpenRouterKey,
      analyzeReputationRisks: widget.analyzeReputationRisks,
      acceptReputationRisks: widget.acceptReputationRisks,
      fixReputationRisks: widget.fixReputationRisks,
      publishPost: widget.publishPost,
      creativeChatAgent: widget.creativeChatAgent,
      creativeContentGenerator: widget.creativeContentGenerator,
      promptIdeasGenerator: widget.promptIdeasGenerator,
      generateCreativeImage: widget.generateCreativeImage,
      creationDrafts: widget.creationDrafts,
    );
  }
}
