import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:lixi_qr_2027/app/constants.dart';

class VipPurchaseState {
  const VipPurchaseState({
    this.isVipUnlocked = false,
    this.storeAvailable = false,
    this.isLoading = true,
    this.isPurchasing = false,
    this.productDetails,
    this.statusMessage,
    this.errorMessage,
  });

  final bool isVipUnlocked;
  final bool storeAvailable;
  final bool isLoading;
  final bool isPurchasing;
  final ProductDetails? productDetails;
  final String? statusMessage;
  final String? errorMessage;

  String get displayPrice =>
      productDetails?.price ?? AppConstants.vipTemplatesFallbackPrice;

  VipPurchaseState copyWith({
    bool? isVipUnlocked,
    bool? storeAvailable,
    bool? isLoading,
    bool? isPurchasing,
    ProductDetails? productDetails,
    String? statusMessage,
    bool clearStatus = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VipPurchaseState(
      isVipUnlocked: isVipUnlocked ?? this.isVipUnlocked,
      storeAvailable: storeAvailable ?? this.storeAvailable,
      isLoading: isLoading ?? this.isLoading,
      isPurchasing: isPurchasing ?? this.isPurchasing,
      productDetails: productDetails ?? this.productDetails,
      statusMessage:
          clearStatus ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Quản lý gói VIP 30 mẫu thiệp qua In-App Purchase chuẩn Apple App Store & Google Play.
/// Sản phẩm dạng Non-Consumable (mua 1 lần mở khóa vĩnh viễn + hỗ trợ Khôi phục giao dịch).
class VipPurchaseController extends StateNotifier<VipPurchaseState> {
  VipPurchaseController() : super(const VipPurchaseState()) {
    _init();
  }

  static const String _vipUnlockedKey = 'vip_templates_2027_unlocked_v1';
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;

  Future<void> _init() async {
    // 1. Khôi phục trạng thái VIP đã lưu an toàn trên máy để dùng offline ngay lập tức.
    var unlocked = false;
    try {
      unlocked = (await _secureStorage.read(key: _vipUnlockedKey)) == 'true';
    } catch (_) {
      unlocked = false;
    }

    state = state.copyWith(isVipUnlocked: unlocked);

    // 2. Kết nối StoreKit (iOS) / Google Play Billing (Android).
    try {
      final available = await _iap.isAvailable();
      if (!available) {
        state = state.copyWith(storeAvailable: false, isLoading: false);
        return;
      }

      _purchaseSub = _iap.purchaseStream.listen(
        _onPurchaseUpdates,
        onError: (Object err) {
          state = state.copyWith(
            isPurchasing: false,
            errorMessage: 'Lỗi kết nối cửa hàng thanh toán: $err',
          );
        },
      );

      await refreshProduct();
    } catch (e) {
      state = state.copyWith(
        storeAvailable: false,
        isLoading: false,
        errorMessage: kDebugMode ? 'Store chưa sẵn sàng: $e' : null,
      );
    }
  }

  Future<void> refreshProduct() async {
    try {
      final available = await _iap.isAvailable();
      if (!available) {
        state = state.copyWith(storeAvailable: false, isLoading: false);
        return;
      }
      final response = await _iap.queryProductDetails(
        {AppConstants.vipTemplatesProductId},
      );
      ProductDetails? found;
      for (final item in response.productDetails) {
        if (item.id == AppConstants.vipTemplatesProductId) {
          found = item;
          break;
        }
      }
      state = state.copyWith(
        storeAvailable: true,
        isLoading: false,
        productDetails: found,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        storeAvailable: false,
        isLoading: false,
        errorMessage: kDebugMode ? 'Không tải được giá sản phẩm: $e' : null,
      );
    }
  }

  Future<void> buyVipTemplates() async {
    if (state.isVipUnlocked || state.isPurchasing) return;
    state = state.copyWith(
      isPurchasing: true,
      clearError: true,
      clearStatus: true,
    );

    try {
      final available = await _iap.isAvailable();
      if (!available) {
        state = state.copyWith(
          isPurchasing: false,
          errorMessage:
              'Không kết nối được App Store / Google Play. Vui lòng kiểm tra tài khoản cửa hàng và kết nối mạng.',
        );
        return;
      }

      var product = state.productDetails;
      if (product == null) {
        await refreshProduct();
        product = state.productDetails;
      }

      if (product == null) {
        state = state.copyWith(
          isPurchasing: false,
          errorMessage:
              'Gói VIP (${AppConstants.vipTemplatesProductId}) chưa được kích hoạt trên App Store Connect / Google Play Console. Vui lòng thử lại sau khi phát hành trên Store.',
        );
        return;
      }

      final purchaseParam = PurchaseParam(productDetails: product);
      final started = await _iap.buyNonConsumable(purchaseParam: purchaseParam);
      if (!started) {
        state = state.copyWith(
          isPurchasing: false,
          errorMessage: 'Không thể khởi tạo giao dịch. Vui lòng thử lại.',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isPurchasing: false,
        errorMessage: 'Giao dịch không thành công: $e',
      );
    }
  }

  /// Khôi phục giao dịch đã mua trước đó (bắt buộc theo quy định Apple App Store & Google Play).
  Future<void> restorePurchases() async {
    if (state.isPurchasing) return;
    state = state.copyWith(
      isPurchasing: true,
      clearError: true,
      statusMessage: 'Đang kiểm tra lịch sử giao dịch trên cửa hàng...',
    );

    try {
      final available = await _iap.isAvailable();
      if (!available) {
        state = state.copyWith(
          isPurchasing: false,
          clearStatus: true,
          errorMessage:
              'Không kết nối được App Store / Google Play để khôi phục giao dịch.',
        );
        return;
      }

      await _iap.restorePurchases();

      // Đợi luồng purchaseStream trả về nếu có đơn cũ; nếu không có đơn nào vẫn tắt trạng thái loading.
      Future<void>.delayed(const Duration(seconds: 3), () {
        if (!mounted) return;
        if (state.isPurchasing) {
          state = state.copyWith(
            isPurchasing: false,
            statusMessage: state.isVipUnlocked
                ? 'Đã khôi phục gói VIP thành công!'
                : 'Không tìm thấy giao dịch VIP trước đó trên tài khoản này.',
          );
        }
      });
    } catch (e) {
      state = state.copyWith(
        isPurchasing: false,
        clearStatus: true,
        errorMessage: 'Không thể khôi phục giao dịch: $e',
      );
    }
  }

  Future<void> _onPurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.productID != AppConstants.vipTemplatesProductId) {
        if (purchase.pendingCompletePurchase) {
          await _iap.completePurchase(purchase);
        }
        continue;
      }

      switch (purchase.status) {
        case PurchaseStatus.pending:
          state = state.copyWith(
            isPurchasing: true,
            statusMessage: 'Đang chờ xác nhận thanh toán từ cửa hàng...',
            clearError: true,
          );
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _unlockVipPersisted();
          state = state.copyWith(
            isVipUnlocked: true,
            isPurchasing: false,
            clearError: true,
            statusMessage: purchase.status == PurchaseStatus.restored
                ? 'Đã khôi phục gói VIP 30 mẫu thiệp thành công!'
                : 'Mở khóa VIP thành công! Bạn đã sở hữu trọn bộ 30 mẫu thiệp Tết 2027.',
          );
        case PurchaseStatus.canceled:
          state = state.copyWith(
            isPurchasing: false,
            clearError: true,
            statusMessage: 'Bạn đã hủy giao dịch.',
          );
        case PurchaseStatus.error:
          state = state.copyWith(
            isPurchasing: false,
            clearStatus: true,
            errorMessage:
                purchase.error?.message ?? 'Thanh toán thất bại. Vui lòng thử lại.',
          );
      }

      if (purchase.pendingCompletePurchase) {
        await _iap.completePurchase(purchase);
      }
    }
  }

  Future<void> _unlockVipPersisted() async {
    try {
      await _secureStorage.write(key: _vipUnlockedKey, value: 'true');
    } catch (_) {
      // Bỏ qua lỗi lưu cục bộ hiếm gặp, trạng thái trong RAM vẫn được mở khóa.
    }
  }

  /// Chỉ dùng trong bản Debug (kDebugMode) để lập trình viên test luồng VIP/Free mà không ảnh hưởng bản phát hành Store.
  Future<void> debugToggleVipForTesting() async {
    if (!kDebugMode) return;
    final next = !state.isVipUnlocked;
    try {
      await _secureStorage.write(
        key: _vipUnlockedKey,
        value: next ? 'true' : 'false',
      );
    } catch (_) {}
    state = state.copyWith(
      isVipUnlocked: next,
      clearError: true,
      statusMessage: next
          ? '[Debug] Đã bật trạng thái VIP để kiểm thử.'
          : '[Debug] Đã tắt trạng thái VIP về bản Miễn phí.',
    );
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearStatus: true);
  }

  @override
  void dispose() {
    _purchaseSub?.cancel();
    super.dispose();
  }
}

final vipPurchaseProvider =
    StateNotifierProvider<VipPurchaseController, VipPurchaseState>((ref) {
  return VipPurchaseController();
});
