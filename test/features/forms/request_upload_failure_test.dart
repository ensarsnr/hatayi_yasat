@TestOn('vm')
library;

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:life_shared/life_shared.dart';
import 'package:lifeclient/core/dependency/project_dependency.dart';
import 'package:lifeclient/core/dependency/project_dependency_items.dart';
import 'package:lifeclient/core/service/analytics/analytics_service.dart';
import 'package:lifeclient/core/service/auth/auth_service.dart';
import 'package:lifeclient/core/service/user/user_service.dart';
import 'package:lifeclient/features/sub_feature/forms/place_request/model/open_and_close_time_validation_model.dart';
import 'package:lifeclient/features/sub_feature/forms/place_request/model/place_request_model.dart';
import 'package:lifeclient/features/sub_feature/forms/place_request/provider/place_request_provider.dart';
import 'package:lifeclient/features/sub_feature/forms/project_request/provider/project_request_provider.dart';
import 'package:lifeclient/product/model/picked_item.dart';
import 'package:lifeclient/product/model/request_project_model.dart';
import 'package:lifeclient/product/utility/state/items/app_provider_state.dart';

final class _FakeAnalytics implements AnalyticsService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

final class _FakeUserService implements UserService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FakeAuthService implements AuthService {
  @override
  Stream<UserModel?> get userStream => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FailingStorage implements CustomStorageService {
  @override
  Future<StorageResult<String>> uploadImage({
    required RootStorageName root,
    required String key,
    required Uint8List fileBytes,
    StorageTypes type = StorageTypes.image,
  }) async => const FirebaseFailure(StorageError.timeout);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late final ProviderContainer container;

  void replace<T extends Object>(T fake) => GetIt.I
    ..unregister<T>()
    ..registerSingleton<T>(fake);

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    ProjectDependency.setup();
    replace<AnalyticsService>(_FakeAnalytics());
    replace<UserService>(_FakeUserService());
    replace<AuthService>(_FakeAuthService());
    replace<CustomStorageService>(_FailingStorage());
    container = ProviderContainer(
      overrides: [
        ProjectDependencyItems.appProviderState.overrideWithBuild(
          (ref, notifier) => const AppProviderState(deviceID: 'device'),
        ),
      ],
    );
  });

  tearDownAll(() => container.dispose());

  test('project request unlocks the form when the upload fails', () async {
    final subscription = container.listen(
      projectRequestProviderProvider,
      (_, _) {},
    );
    addTearDown(subscription.close);

    final isSent = await container
        .read(projectRequestProviderProvider.notifier)
        .addNewDataToService(RequestProjectModel.dummyData);

    expect(isSent, isFalse);
    expect(subscription.read().isSendingRequest, isFalse);
  });

  test('place request unlocks the form when the upload fails', () async {
    final subscription = container.listen(
      placeRequestProviderProvider,
      (_, _) {},
    );
    addTearDown(subscription.close);

    final isSent = await container
        .read(placeRequestProviderProvider.notifier)
        .addNewDataToService(
          PlaceRequestModel(
            placeName: 'n',
            placeDescription: 'd',
            placeOwnerName: 'o',
            placeAddress: 'a',
            placePhoneNumber: '0(532) 123-45-67',
            placeCategory: const CategoryModel(name: 'c', value: 1),
            placeDistrict: TownModel(code: 1, name: 't'),
            imageFile: PickedPhoto(Uint8List(1)),
            timeValidationModel: const OpenAndCloseTimeValidationModel(),
            selectedLocation: const LatLng(36, 36),
            selectedCityId: 'city',
          ),
        );

    expect(isSent, isFalse);
    expect(subscription.read().isSendingRequest, isFalse);
  });
}
