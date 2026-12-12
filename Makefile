.PHONY: ios-customer ios-vendor android-customer android-vendor ios android release deploy-backend

ios-customer: ; scripts/release.sh customer ios
ios-vendor: ; scripts/release.sh vendor ios
android-customer: ; scripts/release.sh customer android
android-vendor: ; scripts/release.sh vendor android
ios: ios-customer ios-vendor
android: android-customer android-vendor
release: ios android
deploy-backend: ; scripts/deploy-backend.sh
