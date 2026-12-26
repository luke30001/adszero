import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'adapters/ai_media/OpenRouterAdapter.dart';
import 'adapters/persistence/EnvironmentSecretVaultAdapter.dart';
import 'adapters/persistence/FileBrandRepositoryAdapter.dart';
import 'adapters/persistence/FileReadImageAdapter.dart';
import 'adapters/persistence/FileSaveImageAdapter.dart';
import 'adapters/persistence/FileSelfDestructAdapter.dart';
import 'adapters/social/WebAccountPageSelectionAdapter.dart';
import 'adapters/social/WebMetaOAuthAdapter.dart';
import 'adapters/social/WebRefreshSocialAdapter.dart';
import 'adapters/ui/AdsZeroApp.dart';
import 'core/AnalisiCrescita/ReputationRisk/CyberRiskAnalyzer.dart';
import 'core/ProduzioneInvio/Brand/DeleteBrandUseCase.dart';
import 'core/ProduzioneInvio/Brand/DestroyAllDataUseCase.dart';
import 'core/ProduzioneInvio/Brand/ListBrandsUseCase.dart';
import 'core/ProduzioneInvio/Brand/SaveBrandUseCase.dart';
import 'core/ProduzioneInvio/Social/ListAccountPagesUseCase.dart';
import 'core/ProduzioneInvio/Social/MetaOAuthUseCase.dart';
import 'core/ProduzioneInvio/Social/RefreshSocialPostsUseCase.dart';
import 'core/shared_domain/CredentialRef.dart';
import 'core/shared_domain/ImageStore.dart';
import 'ports/inbound/DeleteBrandInputPort.dart';
import 'ports/inbound/DestroyAllDataInputPort.dart';
import 'ports/inbound/ListAccountPagesInputPort.dart';
import 'ports/inbound/ListBrandsInputPort.dart';
import 'ports/inbound/MetaOAuthInputPort.dart';
import 'ports/inbound/RefreshSocialPostsInputPort.dart';
import 'ports/inbound/SaveBrandInputPort.dart';
import 'ports/persistence/BrandRepository.dart';
import 'ports/social/MetaOAuthPort.dart';
import 'ports/social/SocialFeedPort.dart';

void main() {
  const String defaultMetaAppId = '1059230896429348';
  const String defaultMetaConfigId = '1173415095599528';
  const String metaAppIdDefine = String.fromEnvironment('META_APP_ID');
  const String metaConfigIdDefine = String.fromEnvironment('META_CONFIG_ID');
  final String metaAppId =
      (Platform.environment['META_APP_ID'] ??
              (metaAppIdDefine.isEmpty ? defaultMetaAppId : metaAppIdDefine))
          .trim();
  final String metaConfigId =
      (Platform.environment['META_CONFIG_ID'] ??
              (metaConfigIdDefine.isEmpty
                  ? defaultMetaConfigId
                  : metaConfigIdDefine))
          .trim();
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final ImageStore imageStore = const ImageStore(
    saveImage: FileSaveImageAdapter(),
    readImage: FileReadImageAdapter(),
  );
  final BrandRepository brandRepository = FileBrandRepositoryAdapter(
    images: imageStore,
  );
  final FileSelfDestructAdapter selfDestruct = const FileSelfDestructAdapter();
  const EnvironmentSecretVaultAdapter vault =
      EnvironmentSecretVaultAdapter();
  final OpenRouterAdapter llm = OpenRouterAdapter(
    vault: vault,
    credentialRef: const CredentialRef('OPENROUTER_API_KEY'),
    appName: 'AdsZero',
  );
  final CyberRiskAnalyzer analyzer = CyberRiskAnalyzer(llm: llm);
  final SocialFeedPort feed = const WebRefreshSocialAdapter();
  final WebAccountPageSelectionAdapter accountPages =
      const WebAccountPageSelectionAdapter();
  final MetaOAuthPort metaOAuthPort = WebMetaOAuthAdapter(
    navigatorKey: navigatorKey,
    appId: metaAppId,
    configId: metaConfigId,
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
    ),
  );
}
