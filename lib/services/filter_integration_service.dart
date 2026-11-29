import 'package:flutter/foundation.dart';
import '../models/filter_models.dart';
import '../services/digital_filter.dart';
import '../controllers/channel_controller.dart';

/// Filter integration service for the recording pipeline
/// Handles applying filters to real-time data streams
class FilterIntegrationService {
  /// Active filter chain per channel, applied in order.
  final Map<String, List<DigitalFilter>> _activeFilters = {};

  /// Filter designs per channel, in the same order as the chain.
  final Map<String, List<FilterDesign>> _filterDesigns = {};

  /// Whether filtering is enabled
  bool _filteringEnabled = false;

  /// Constructor
  FilterIntegrationService({bool filteringEnabled = false})
    : _filteringEnabled = filteringEnabled;

  // ============= GETTERS =============

  /// Check if filtering is enabled
  bool get isFilteringEnabled => _filteringEnabled;

  /// First active filter for a channel, or null.
  DigitalFilter? getActiveFilter(String channelId) {
    final chain = _activeFilters[channelId];
    return chain == null || chain.isEmpty ? null : chain.first;
  }

  /// First filter design for a channel, or null.
  FilterDesign? getFilterDesign(String channelId) {
    final designs = _filterDesigns[channelId];
    return designs == null || designs.isEmpty ? null : designs.first;
  }

  /// All filter designs for a channel, in order.
  List<FilterDesign> getFilterDesigns(String channelId) =>
      List.unmodifiable(_filterDesigns[channelId] ?? const []);

  /// Check if channel has an active filter chain.
  bool hasActiveFilter(String channelId) =>
      _activeFilters[channelId]?.isNotEmpty ?? false;

  // ============= FILTER MANAGEMENT =============

  /// Enable/disable filtering
  void setFilteringEnabled(bool enabled) {
    _filteringEnabled = enabled;
  }

  /// Replace a channel's filter chain. Stages run in list order.
  void setChannelChain(String channelId, List<FilterDesign> designs) {
    final filters = <DigitalFilter>[];
    final accepted = <FilterDesign>[];

    for (final design in designs) {
      final validationError = design.validate();
      if (validationError != null) {
        debugPrint(
          '❌ Filter validation failed for $channelId: $validationError',
        );
        continue;
      }

      try {
        final coefficients = design.designFilter();
        var invalid =
            coefficients.gain.isNaN ||
            coefficients.gain.isInfinite ||
            coefficients.gain.abs() > 1e10;
        for (final section in coefficients.sos) {
          for (final coefficient in section) {
            if (coefficient.isNaN ||
                coefficient.isInfinite ||
                coefficient.abs() > 1e10) {
              invalid = true;
              break;
            }
          }
          if (invalid) break;
        }
        if (invalid) {
          debugPrint('❌ Filter has invalid coefficients - not applying');
          continue;
        }
        filters.add(DigitalFilter(coefficients));
        accepted.add(design);
      } catch (e) {
        debugPrint('❌ Error applying filter to $channelId: $e');
      }
    }

    if (accepted.isEmpty) {
      removeFilterFromChannel(channelId);
      return;
    }

    _activeFilters[channelId] = filters;
    _filterDesigns[channelId] = accepted;
    debugPrint(
      '✅ Filter chain applied to $channelId: '
      '${accepted.map((d) => d.type.name).join(' → ')}',
    );
  }

  /// Apply one filter to a channel, replacing any existing chain.
  void applyFilterToChannel(String channelId, FilterDesign filterDesign) {
    setChannelChain(channelId, [filterDesign]);
  }

  /// Remove filter from a channel.
  void removeFilterFromChannel(String channelId) {
    _activeFilters.remove(channelId);
    _filterDesigns.remove(channelId);
  }

  /// Clear all filters
  void clearAllFilters() {
    _activeFilters.clear();
    _filterDesigns.clear();
  }

  /// Apply filter to all channels with same design
  void applyFilterToAllChannels(FilterDesign filterDesign) {
    for (final key in _activeFilters.keys) {
      applyFilterToChannel(key, filterDesign);
    }
  }

  // ============= SAMPLE PROCESSING =============

  /// Process a sample through every filter in the channel chain.
  double processSample(String channelId, double sample) {
    if (!_filteringEnabled) return sample;

    final chain = _activeFilters[channelId];
    if (chain == null || chain.isEmpty) return sample;

    try {
      var result = sample;
      for (final filter in chain) {
        result = filter.processSample(result);
        if (result.isNaN || result.isInfinite) {
          for (final stage in chain) {
            stage.reset();
          }
          return sample;
        }
      }
      return result;
    } catch (e) {
      debugPrint('⚠️ Filter error on $channelId: $e');
      return sample;
    }
  }

  /// Process multiple samples through the channel chain.
  List<double> processSamples(String channelId, List<double> samples) {
    if (!_filteringEnabled) return samples;

    final chain = _activeFilters[channelId];
    if (chain == null || chain.isEmpty) return samples;

    var output = samples;
    for (final filter in chain) {
      output = output.map((s) => filter.processSample(s)).toList();
    }
    return output;
  }

  /// Process batch of samples offline (with optional zero-phase).
  List<double> processBatch(
    String channelId,
    List<double> samples, {
    bool zeroPhase = false,
  }) {
    final designs = _filterDesigns[channelId];
    if (designs == null || designs.isEmpty) return samples;

    return OfflineFilter.applyFilterChain(
      samples,
      designs,
      zeroPhase: zeroPhase,
    );
  }

  // ============= FILTER INFO =============

  /// Get filter information string for display.
  String getFilterInfo(String channelId) {
    final designs = _filterDesigns[channelId];
    if (designs == null || designs.isEmpty) return 'No filter';

    return designs
        .map((design) {
          final high = design.cutoffHigh != null
              ? ' - ${design.cutoffHigh!.toStringAsFixed(2)}'
              : '';
          return '${design.type.name.toUpperCase()} @'
              ' ${design.cutoffLow.toStringAsFixed(2)}$high Hz';
        })
        .join(' → ');
  }

  /// Get all active filters info
  Map<String, String> getAllFiltersInfo() {
    final info = <String, String>{};
    for (final entry in _filterDesigns.entries) {
      info[entry.key] = getFilterInfo(entry.key);
    }
    return info;
  }

  // ============= RESET =============

  /// Reset service (clear all data)
  void reset() {
    _activeFilters.clear();
    _filterDesigns.clear();
    _filteringEnabled = false;
  }
}

/// Extension for ChannelController to add filter support
extension FilterSupport on ChannelController {
  /// Global filter service (shared across controller)
  static final FilterIntegrationService _filterService =
      FilterIntegrationService();

  /// Get filter service
  FilterIntegrationService get filterService => _filterService;
}

/// Bridge class to handle filtered data flow
class FilteredDataBridge {
  final FilterIntegrationService filterService;
  final ChannelController channelController;

  FilteredDataBridge({
    required this.filterService,
    required this.channelController,
  });

  /// Add filtered data point to channel
  void addFilteredDataPoint(String channelId, double value) {
    filterService.setFilteringEnabled(true);
    final filteredValue = filterService.processSample(channelId, value);
    channelController.addDataPoint(channelId, filteredValue);
  }

  /// Add filtered data points (synchronized)
  void addFilteredDataPointsSync(Map<String, double> channelValues) {
    if (!filterService.isFilteringEnabled) {
      channelController.addDataPointsSync(channelValues);
      return;
    }

    final filteredValues = <String, double>{};
    for (final entry in channelValues.entries) {
      filteredValues[entry.key] = filterService.processSample(
        entry.key,
        entry.value,
      );
    }
    channelController.addDataPointsSync(filteredValues);
  }

  /// Get filter status for channel
  String getFilterStatus(String channelId) {
    if (!filterService.hasActiveFilter(channelId)) {
      return 'No filter';
    }
    return filterService.getFilterInfo(channelId);
  }

  /// Apply filter to channel
  void applyFilter(String channelId, FilterDesign design) {
    filterService.applyFilterToChannel(channelId, design);
  }

  /// Remove filter from channel
  void removeFilter(String channelId) {
    filterService.removeFilterFromChannel(channelId);
  }

  /// Enable/disable all filtering
  void setFilteringEnabled(bool enabled) {
    filterService.setFilteringEnabled(enabled);
  }

  /// Clear all filters
  void clearAllFilters() {
    filterService.clearAllFilters();
  }
}
