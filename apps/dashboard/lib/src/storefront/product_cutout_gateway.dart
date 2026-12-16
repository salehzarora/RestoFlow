import 'dart:typed_data';

import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
import 'product_cutout_processor.dart';

/// Private original and server-proven generation, captured before processing.
class ProductCutoutOriginal {
  const ProductCutoutOriginal({
    required this.bytes,
    required this.mimeType,
    required this.sourceKey,
    required this.sourceGeneration,
    this.selectedDerivativeId,
    this.selectedCutout,
    this.selectedOriginal = false,
    this.selectionStale = false,
  });
  final Uint8List bytes;
  final String mimeType;
  final String sourceKey;
  final String sourceGeneration;
  final String? selectedDerivativeId;
  final ProductCutoutCandidate? selectedCutout;
  // A null cutout can also mean an unchecked or inaccessible derivative.
  // Only source verification can distinguish a selected Original or stale ID.
  final bool selectedOriginal;
  final bool selectionStale;
}

enum ProductCutoutPublishStatus {
  published,
  uncertain,
  staleSource,
  denied,
  unavailable,
}

class ProductCutoutPublishResult {
  const ProductCutoutPublishResult(this.status);
  final ProductCutoutPublishStatus status;
}

/// Dashboard-only seam. Candidate bytes stay private until the existing
/// authorized publication flow validates ownership and source generation.
abstract interface class ProductCutoutGateway {
  Future<ProductCutoutOriginal> loadOriginal(
    MenuItem item, {
    bool includeSelectedCutout = false,
  });

  /// Explicitly publishes a bounded Original for product details only.
  /// Must not select a derivative, upload a candidate, or change the menu image.
  Future<ProductCutoutPublishResult> prepareDetailOriginal({
    required MenuItem item,
    required ProductCutoutOriginal original,
    required String requestId,
  });

  /// null candidate selects Original. Implementations MUST NOT change the
  /// menu image pointer or overwrite the original. Retry uses the same id.
  Future<ProductCutoutPublishResult> publish({
    required MenuItem item,
    required ProductCutoutOriginal original,
    required String requestId,
    Uint8List? candidateBytes,
    String? candidateMimeType,
  });
}
