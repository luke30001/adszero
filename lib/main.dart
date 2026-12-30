import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'adapters/ai_media/OpenRouterAdapter.dart';
import 'adapters/ai_media/OpenRouterImageAdapter.dart';
import 'adapters/ai_media/OpenRouterKeyAdapter.dart';
import 'adapters/persistence/FileAppSettingsRepositoryAdapter.dart';
import 'adapters/persistence/FileBrandRepositoryAdapter.dart';
import 'adapters/persistence/FileCreationDraftRepositoryAdapter.dart';
import 'adapters/persistence/FileReadImageAdapter.dart';
import 'adapters/persistence/FileSaveImageAdapter.dart';
import 'adapters/persistence/FileSelfDestructAdapter.dart';
import 'adapters/social/WebAccountPageSelectionAdapter.dart';
import 'adapters/social/WebMetaOAuthAdapter.dart';
import 'adapters/social/WebPublishSocialAdapter.dart';
import 'adapters/social/WebRefreshSocialAdapter.dart';
import 'adapters/ui/AdsZeroApp.dart';
import 'core/AnalisiCrescita/ReputationRisk/AcceptReputationRisksUseCase.dart';
import 'core/AnalisiCrescita/ReputationRisk/AnalyzeReputationRisksUseCase.dart';
import 'core/AnalisiCrescita/ReputationRisk/CyberRiskAnalyzer.dart';
import 'core/AnalisiCrescita/ReputationRisk/FixReputationRisksUseCase.dart';
import 'core/AnalisiCrescita/ReputationRisk/ReputationRiskAnalyzer.dart';
import 'core/Fondazione/AppSettings/AppSettings.dart';
import 'core/ProduzioneInvio/Brand/DeleteBrandUseCase.dart';
import 'core/ProduzioneInvio/Brand/DestroyAllDataUseCase.dart';
import 'core/ProduzioneInvio/Brand/ListBrandsUseCase.dart';
import 'core/ProduzioneInvio/Brand/SaveBrandUseCase.dart';
import 'core/ProduzioneInvio/Creation/CreationDraftsUseCase.dart';
import 'core/ProduzioneInvio/Creation/CreativeChatAgent.dart';
import 'core/ProduzioneInvio/Creation/CreativeContentGenerator.dart';
import 'core/ProduzioneInvio/Creation/GenerateCreativeImageUseCase.dart';
import 'core/ProduzioneInvio/Creation/PromptIdeasGenerator.dart';
import 'core/ProduzioneInvio/Settings/LoadAppSettingsUseCase.dart';
import 'core/ProduzioneInvio/Settings/SaveAppSettingsUseCase.dart';
import 'core/ProduzioneInvio/Settings/TestOpenRouterKeyUseCase.dart';
import 'core/ProduzioneInvio/Social/ListAccountPagesUseCase.dart';
import 'core/ProduzioneInvio/Social/MetaOAuthUseCase.dart';
import 'core/ProduzioneInvio/Social/PublishSocialPostUseCase.dart';
import 'core/ProduzioneInvio/Social/RefreshSocialPostsUseCase.dart';
import 'core/shared_domain/CredentialRef.dart';
import 'core/shared_domain/ImageStore.dart';
import 'cred.dart';
import 'ports/inbound/DeleteBrandInputPort.dart';
import 'ports/inbound/DestroyAllDataInputPort.dart';
import 'ports/inbound/ListAccountPagesInputPort.dart';
import 'ports/inbound/ListBrandsInputPort.dart';
import 'ports/inbound/LoadAppSettingsInputPort.dart';
import 'ports/inbound/MetaOAuthInputPort.dart';
import 'ports/inbound/RefreshSocialPostsInputPort.dart';
import 'ports/inbound/SaveAppSettingsInputPort.dart';
import 'ports/inbound/SaveBrandInputPort.dart';
import 'ports/persistence/BrandRepository.dart';
import 'ports/social/MetaOAuthPort.dart';
import 'ports/social/SocialFeedPort.dart';

void main() {
  const String defaultMetaAppId = '1059230896429348';
  const String defaultMetaConfigId = '1173415095599528';
  const String metaAppIdDefine = String.fromEnvironment('META_APP_ID');
  const String metaConfigIdDefine = String.fromEnvironment('META_CONFIG_ID');
  const String metaAppSecretDefine = String.fromEnvironment('META_APP_SECRET');
  const String openRouterApiKeyDefine = String.fromEnvironment(
    'OPENROUTER_API_KEY',
  );
  final String metaAppId = _firstNonEmpty(<String>[
    Platform.environment['META_APP_ID'] ?? '',
    metaAppIdDefine,
    Cred.metaAppId,
    defaultMetaAppId,
  ]);
  final String metaConfigId = _firstNonEmpty(<String>[
    Platform.environment['META_CONFIG_ID'] ?? '',
    metaConfigIdDefine,
    Cred.metaConfigId,
    defaultMetaConfigId,
  ]);
  final String metaAppSecret = _firstNonEmpty(<String>[
    Platform.environment['META_APP_SECRET'] ?? '',
    metaAppSecretDefine,
    Cred.metaAppSecret,
  ]);
  final String openRouterApiKey = _firstNonEmpty(<String>[
    Platform.environment['OPENROUTER_API_KEY'] ?? '',
    openRouterApiKeyDefine,
    Cred.openRouterApiKey,
  ]);
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final ImageStore imageStore = const ImageStore(
    saveImage: FileSaveImageAdapter(),
    readImage: FileReadImageAdapter(),
  );
  final BrandRepository brandRepository = FileBrandRepositoryAdapter(
    images: imageStore,
  );
  final FileSelfDestructAdapter selfDestruct = const FileSelfDestructAdapter();
  final FileAppSettingsRepositoryAdapter settingsRepository =
      FileAppSettingsRepositoryAdapter(
        defaults: AppSettings(
          metaAppId: metaAppId,
          metaConfigId: metaConfigId,
          metaAppSecret: metaAppSecret,
          openRouterApiKey: openRouterApiKey,
        ),
      );
  final OpenRouterAdapter llm = OpenRouterAdapter(
    vault: settingsRepository,
    credentialRef: const CredentialRef('OPENROUTER_API_KEY'),
    appName: 'AdsZero',
    siteUrl: 'https://www.sofiaprints.com',
  );
  final CyberRiskAnalyzer analyzer = CyberRiskAnalyzer(llm: llm);
  final ReputationRiskAnalyzer reputationRiskAnalyzer =
      ReputationRiskAnalyzer(llm: llm);
  final OpenRouterImageAdapter imageGenerator = OpenRouterImageAdapter(
    vault: settingsRepository,
    siteUrl: 'https://www.sofiaprints.com',
    appName: 'AdsZero',
  );
  final CreativeChatAgent creativeChatAgent = CreativeChatAgent(llm: llm);
  final CreativeContentGenerator creativeContentGenerator =
      CreativeContentGenerator(llm: llm);
  final PromptIdeasGenerator promptIdeasGenerator = PromptIdeasGenerator(
    llm: llm,
  );
  final FileCreationDraftRepositoryAdapter draftRepository =
      FileCreationDraftRepositoryAdapter();
  final SocialFeedPort feed = const WebRefreshSocialAdapter();
  final WebAccountPageSelectionAdapter accountPages =
      const WebAccountPageSelectionAdapter();
  final MetaOAuthPort metaOAuthPort = WebMetaOAuthAdapter(
    navigatorKey: navigatorKey,
    vault: settingsRepository,
  );

  final ListBrandsInputPort listBrands = ListBrandsUseCase(
    repository: brandRepository,
  );
  final SaveBrandInputPort saveBrand = SaveBrandUseCase(
    repository: brandRepository,
  );
  final DeleteBrandInputPort deleteBrand = DeleteBrandUseCase(
    repository: brandRepository,
  );
  final DestroyAllDataInputPort destroyAllData = DestroyAllDataUseCase(
    destructor: selfDestruct,
  );
  final ListAccountPagesInputPort listAccountPages = ListAccountPagesUseCase(
    port: accountPages,
  );
  final LoadAppSettingsInputPort loadSettings = LoadAppSettingsUseCase(
    repository: settingsRepository,
  );
  final SaveAppSettingsInputPort saveSettings = SaveAppSettingsUseCase(
    repository: settingsRepository,
  );
  final MetaOAuthInputPort metaOAuth = MetaOAuthUseCase(port: metaOAuthPort);
  final RefreshSocialPostsInputPort refreshSocialPosts =
      RefreshSocialPostsUseCase(
        feed: feed,
        images: imageStore,
        analyzer: analyzer,
      );

  runApp(
    AdsZeroApp(
      navigatorKey: navigatorKey,
      listBrands: listBrands,
      saveBrand: saveBrand,
      deleteBrand: deleteBrand,
      destroyAllData: destroyAllData,
      listAccountPages: listAccountPages,
      metaOAuth: metaOAuth,
      refreshSocialPosts: refreshSocialPosts,
      loadSettings: loadSettings,
      saveSettings: saveSettings,
      testOpenRouterKey: TestOpenRouterKeyUseCase(
        port: const OpenRouterKeyAdapter(),
      ),
      analyzeReputationRisks: AnalyzeReputationRisksUseCase(
        analyzer: reputationRiskAnalyzer,
      ),
      acceptReputationRisks: const AcceptReputationRisksUseCase(),
      fixReputationRisks: FixReputationRisksUseCase(
        llm: llm,
        imageGenerator: imageGenerator,
      ),
      publishPost: PublishSocialPostUseCase(
        port: const WebPublishSocialAdapter(),
      ),
      creativeChatAgent: creativeChatAgent,
      creativeContentGenerator: creativeContentGenerator,
      promptIdeasGenerator: promptIdeasGenerator,
      generateCreativeImage: GenerateCreativeImageUseCase(
        generator: imageGenerator,
        images: imageStore,
      ),
      creationDrafts: CreationDraftsUseCase(repository: draftRepository),
    ),
  );
}

String _firstNonEmpty(List<String> values) {
  for (final String value in values) {
    final String trimmed = value.trim();
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
  }
  return '';
}
