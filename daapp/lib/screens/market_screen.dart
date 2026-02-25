import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/utils/mock_data.dart';
import 'package:farmer_assistant/theme/colors.dart';
import 'package:farmer_assistant/models/market.dart';
import 'package:farmer_assistant/providers/language_provider.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  List<MarketPrice> _marketPrices = [];
  String _selectedMarket = 'all_markets';
  String _sortBy = 'price_high_to_low';
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  // Market filter options
  final List<String> _allMarketKeys = [
    'all_markets',
    'addis_mercato',
    'shashemene_market',
    'bahir_dar_market',
    'yirgacheffe_market',
    'humera_market',
    'gonder_market',
  ];

  final List<String> _sortOptionKeys = [
    'price_high_to_low',
    'price_low_to_high',
    'name_a_to_z',
    'name_z_to_a',
    'recently_updated',
  ];

  // High-quality crop images from Unsplash
  final Map<String, String> _cropImages = {
    'Maize': 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?w=400&h=400&fit=crop&crop=center', // Corn
    'Wheat': 'https://images.unsplash.com/photo-1559526324-4b87b5e36e44?w=400&h=400&fit=crop&crop=center', // Wheat field
    'Teff': 'https://images.unsplash.com/photo-1593115057322-e94b77572f20?w=400&h=400&fit=crop&crop=center', // Teff grains
    'Barley': 'https://images.unsplash.com/photo-1597689010063-86acbcf3b5c9?w=400&h=400&fit=crop&crop=center', // Barley
    'Coffee': 'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=400&h=400&fit=crop&crop=center', // Coffee beans
    'Sorghum': 'https://images.unsplash.com/photo-1548940740-204726a19be3?w=400&h=400&fit=crop&crop=center', // Sorghum
    'Chickpea': 'https://images.unsplash.com/photo-1582721475776-8d5fc2c7553d?w=400&h=400&fit=crop&crop=center', // Chickpeas
    'Lentil': 'https://images.unsplash.com/photo-1563245372-f21724e3856d?w=400&h=400&fit=crop&crop=center', // Lentils
    'Sesame': 'https://images.unsplash.com/photo-1585747860715-2ba37e788b70?w=400&h=400&fit=crop&crop=center', // Sesame seeds
    'Millet': 'https://images.unsplash.com/photo-1560807707-8cc77767d783?w=400&h=400&fit=crop&crop=center', // Millet
    'Rice': 'https://images.unsplash.com/photo-1586201375761-83865001e31c?w=400&h=400&fit=crop&crop=center', // Rice grains
  };

  // Fallback colors for each crop
  final Map<String, Color> _cropColors = {
    'Maize': const Color(0xFFF9A825),
    'Wheat': const Color(0xFFF57C00),
    'Teff': const Color(0xFF795548),
    'Barley': const Color(0xFF8D6E63),
    'Coffee': const Color(0xFF6D4C41),
    'Sorghum': const Color(0xFFD84315),
    'Chickpea': const Color(0xFFEF6C00),
    'Lentil': const Color(0xFFFF9800),
    'Sesame': const Color(0xFFFFB74D),
    'Millet': const Color(0xFFFFA726),
    'Rice': const Color(0xFFFFCC80),
  };

  @override
  void initState() {
    super.initState();
    _loadMarketData();
  }

  void _loadMarketData() {
    setState(() => _isLoading = true);

    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      
      try {
        final mockData = MockData.getMarketPrices();
        final additionalData = _getAdditionalMarketPrices();
        
        final List<MarketPrice> combinedData = [];
        
        if (mockData != null && mockData.isNotEmpty) {
          combinedData.addAll(mockData);
        }
        
        if (additionalData != null && additionalData.isNotEmpty) {
          combinedData.addAll(additionalData);
        }
        
        setState(() {
          _marketPrices = combinedData;
          _isLoading = false;
        });
      } catch (e) {
        if (mounted) {
          setState(() {
            _marketPrices = _getAdditionalMarketPrices();
            _isLoading = false;
          });
        }
      }
    });
  }

  List<MarketPrice> _getAdditionalMarketPrices() {
    final now = DateTime.now();
    return [
      MarketPrice(
        crop: 'Maize',
        market: 'Addis Mercato',
        price: 25.5,
        unit: 'ETB/kg',
        trend: '↑ 2.5%',
        changePercentage: 2.5,
        updateTime: now.subtract(const Duration(hours: 1)),
      ),
      MarketPrice(
        crop: 'Wheat',
        market: 'Shashemene Market',
        price: 32.0,
        unit: 'ETB/kg',
        trend: '↓ 1.2%',
        changePercentage: -1.2,
        updateTime: now.subtract(const Duration(hours: 2)),
      ),
      MarketPrice(
        crop: 'Teff',
        market: 'Bahir Dar Market',
        price: 85.0,
        unit: 'ETB/kg',
        trend: '↑ 5.0%',
        changePercentage: 5.0,
        updateTime: now.subtract(const Duration(hours: 3)),
      ),
      MarketPrice(
        crop: 'Barley',
        market: 'Addis Mercato',
        price: 18.5,
        unit: 'ETB/kg',
        trend: '↑ 3.0%',
        changePercentage: 3.0,
        updateTime: now.subtract(const Duration(hours: 4)),
      ),
      MarketPrice(
        crop: 'Sorghum',
        market: 'Shashemene Market',
        price: 22.0,
        unit: 'ETB/kg',
        trend: '↓ 0.5%',
        changePercentage: -0.5,
        updateTime: now.subtract(const Duration(hours: 5)),
      ),
      MarketPrice(
        crop: 'Chickpea',
        market: 'Bahir Dar Market',
        price: 45.0,
        unit: 'ETB/kg',
        trend: '↑ 4.2%',
        changePercentage: 4.2,
        updateTime: now.subtract(const Duration(hours: 6)),
      ),
      MarketPrice(
        crop: 'Lentil',
        market: 'Addis Mercato',
        price: 55.0,
        unit: 'ETB/kg',
        trend: '↑ 6.0%',
        changePercentage: 6.0,
        updateTime: now.subtract(const Duration(hours: 7)),
      ),
      MarketPrice(
        crop: 'Coffee',
        market: 'Yirgacheffe Market',
        price: 285.5,
        unit: 'ETB/kg',
        trend: '↑ 8.2%',
        changePercentage: 8.2,
        updateTime: now.subtract(const Duration(hours: 1)),
      ),
      MarketPrice(
        crop: 'Sesame',
        market: 'Humera Market',
        price: 95.0,
        unit: 'ETB/kg',
        trend: '↑ 12.5%',
        changePercentage: 12.5,
        updateTime: now.subtract(const Duration(hours: 2)),
      ),
      MarketPrice(
        crop: 'Millet',
        market: 'Gonder Market',
        price: 22.0,
        unit: 'ETB/kg',
        trend: '↓ 1.2%',
        changePercentage: -1.2,
        updateTime: now.subtract(const Duration(hours: 3)),
      ),
      MarketPrice(
        crop: 'Rice',
        market: 'Addis Mercato',
        price: 38.0,
        unit: 'ETB/kg',
        trend: '↑ 2.8%',
        changePercentage: 2.8,
        updateTime: now.subtract(const Duration(hours: 4)),
      ),
    ];
  }

  Widget _buildCropImage(String cropName, {double size = 40}) {
    final imageUrl = _cropImages[cropName] ?? 'https://images.unsplash.com/photo-1500382017468-9049fed747ef?w=400&h=400&fit=crop';
    final cropColor = _cropColors[cropName] ?? AppColors.primaryGreen;
    
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 8,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          width: size,
          height: size,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              decoration: BoxDecoration(
                color: cropColor.withOpacity(0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: CircularProgressIndicator(
                  color: cropColor,
                  strokeWidth: 2,
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    cropColor.withOpacity(0.8),
                    cropColor.withOpacity(0.6),
                  ],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  cropName.substring(0, 1),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: size * 0.3,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _getLocalizedCropName(String englishCropName, LanguageProvider languageProvider) {
    final cropMap = {
      'All Crops': 'all_crops',
      'Maize': 'maize',
      'Wheat': 'wheat',
      'Teff': 'teff',
      'Barley': 'barley',
      'Coffee': 'coffee',
      'Sorghum': 'sorghum',
      'Chickpea': 'chickpea',
      'Lentil': 'lentil',
      'Sesame': 'sesame',
      'Millet': 'millet',
      'Rice': 'rice',
    };

    final cropKey = cropMap[englishCropName] ?? englishCropName.toLowerCase();
    return languageProvider.getLocalizedString(cropKey);
  }

  String _getLocalizedMarketName(String englishMarketName, LanguageProvider languageProvider) {
    final marketMap = {
      'Addis Mercato': 'addis_mercato',
      'Shashemene Market': 'shashemene_market',
      'Bahir Dar Market': 'bahir_dar_market',
      'Yirgacheffe Market': 'yirgacheffe_market',
      'Humera Market': 'humera_market',
      'Gonder Market': 'gonder_market',
      'Mercato': 'mercato',
    };

    final marketKey = marketMap[englishMarketName] ?? 
        englishMarketName.toLowerCase().replaceAll(' ', '_');
    return languageProvider.getLocalizedString(marketKey);
  }

  String _getLocalizedTrend(String trend, LanguageProvider languageProvider) {
    if (trend.contains('↑')) {
      return languageProvider.getLocalizedString('trend_up');
    } else if (trend.contains('↓')) {
      return languageProvider.getLocalizedString('trend_down');
    }
    return trend;
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    final titleSize = w * 0.042;
    final bodySize = w * 0.033;
    final smallSize = w * 0.028;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark ? Colors.grey.shade900 : Colors.grey.shade50,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: AppColors.primaryGreen,
              ),
              SizedBox(height: h * 0.02),
              Text(
                languageProvider.getLocalizedString('loading_market_data'),
                style: TextStyle(
                  fontSize: bodySize,
                  color: isDark ? Colors.white70 : Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    List<MarketPrice> filtered = [];
    try {
      filtered = _marketPrices.where((p) {
        if (p == null) return false;
        
        final englishCropName = p.crop ?? '';
        final englishMarketName = p.market ?? '';
        final searchTerm = _searchController.text.toLowerCase();
        
        final matchesSearch = searchTerm.isEmpty ||
            englishCropName.toLowerCase().contains(searchTerm) ||
            englishMarketName.toLowerCase().contains(searchTerm);

        final matchesMarket = _selectedMarket == 'all_markets' || 
            _getLocalizedMarketName(p.market ?? '', languageProvider) == 
            languageProvider.getLocalizedString(_selectedMarket);
        
        return matchesSearch && matchesMarket;
      }).toList();

      filtered.sort((a, b) {
        switch (_sortBy) {
          case 'price_low_to_high':
            return (a.price ?? 0).compareTo(b.price ?? 0);
          case 'name_a_to_z':
            return (a.crop ?? '').compareTo(b.crop ?? '');
          case 'name_z_to_a':
            return (b.crop ?? '').compareTo(a.crop ?? '');
          case 'recently_updated':
            return (b.updateTime ?? DateTime.now()).compareTo(a.updateTime ?? DateTime.now());
          default: // 'price_high_to_low'
            return (b.price ?? 0).compareTo(a.price ?? 0);
        }
      });
    } catch (e) {
      filtered = _getAdditionalMarketPrices();
    }

    List<MarketPrice> trending = [];
    try {
      trending = List.from(_marketPrices)
        ..sort((a, b) => (b.changePercentage ?? 0).compareTo(a.changePercentage ?? 0));
    } catch (e) {
      trending = _getAdditionalMarketPrices();
    }

    return Scaffold(
      backgroundColor: isDark ? Colors.grey.shade900 : Colors.grey.shade50,
      body: CustomScrollView(
        slivers: [
          /// MARKET INSIGHT CARD (ROUNDED + MARGIN)
          SliverToBoxAdapter(
            child: Container(
              margin: EdgeInsets.all(w * 0.04),
              padding: EdgeInsets.all(w * 0.05),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primaryGreen,
                    AppColors.secondaryGreen,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryGreen.withOpacity(0.3),
                    blurRadius: 15,
                    spreadRadius: 2,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    languageProvider.getLocalizedString('market_insights'),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: titleSize * 1.1,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(height: h * 0.008),
                  Text(
                    languageProvider.getLocalizedString('market_insights_subtitle'),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: bodySize * 0.95,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),

          /// SEARCH BAR
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: w * 0.04,
                vertical: h * 0.01,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey.shade800 : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: languageProvider.getLocalizedString('search_crops_markets'),
                    hintStyle: TextStyle(
                      color: isDark ? Colors.white70 : Colors.grey.shade600,
                    ),
                    prefixIcon: Icon(Icons.search, color: theme.primaryColor),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, 
                              color: isDark ? Colors.white70 : Colors.grey),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: w * 0.04,
                      vertical: h * 0.018,
                    ),
                  ),
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black,
                    fontSize: bodySize,
                  ),
                  onChanged: (value) => setState(() {}),
                ),
              ),
            ),
          ),

          /// FILTERS IN ONE LINE
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: w * 0.04,
                vertical: h * 0.01,
              ),
              child: Row(
                children: [
                  // Market Filter Dropdown
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey.shade800 : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: w * 0.03,
                          vertical: h * 0.008,
                        ),
                        child: DropdownButton<String>(
                          value: _selectedMarket,
                          isExpanded: true,
                          icon: Icon(Icons.location_on, 
                            color: theme.primaryColor, 
                            size: bodySize * 1.2),
                          underline: const SizedBox(),
                          dropdownColor: isDark ? Colors.grey.shade900 : Colors.white,
                          items: _allMarketKeys.map((String marketKey) {
                            return DropdownMenuItem<String>(
                              value: marketKey,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.store,
                                    size: bodySize,
                                    color: theme.primaryColor,
                                  ),
                                  SizedBox(width: w * 0.02),
                                  Flexible(
                                    child: Text(
                                      languageProvider.getLocalizedString(marketKey),
                                      style: TextStyle(
                                        fontSize: bodySize,
                                        color: isDark ? Colors.white : Colors.black,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            setState(() {
                              _selectedMarket = newValue!;
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                  
                  SizedBox(width: w * 0.03),
                  
                  // Sort By Dropdown
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey.shade800 : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: w * 0.03,
                          vertical: h * 0.008,
                        ),
                        child: DropdownButton<String>(
                          value: _sortBy,
                          isExpanded: true,
                          icon: Icon(Icons.sort, 
                            color: theme.primaryColor, 
                            size: bodySize * 1.2),
                          underline: const SizedBox(),
                          dropdownColor: isDark ? Colors.grey.shade900 : Colors.white,
                          items: _sortOptionKeys.map((String optionKey) {
                            IconData icon;
                            switch (optionKey) {
                              case 'price_high_to_low':
                                icon = Icons.arrow_downward;
                                break;
                              case 'price_low_to_high':
                                icon = Icons.arrow_upward;
                                break;
                              case 'recently_updated':
                                icon = Icons.access_time;
                                break;
                              default:
                                icon = Icons.sort_by_alpha;
                            }
                            
                            return DropdownMenuItem<String>(
                              value: optionKey,
                              child: Row(
                                children: [
                                  Icon(icon, size: bodySize, 
                                    color: theme.primaryColor),
                                  SizedBox(width: w * 0.02),
                                  Flexible(
                                    child: Text(
                                      languageProvider.getLocalizedString(optionKey),
                                      style: TextStyle(
                                        fontSize: bodySize,
                                        color: isDark ? Colors.white : Colors.black,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            setState(() {
                              _sortBy = newValue!;
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          /// TRENDING SECTION
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: w * 0.04,
                vertical: h * 0.015,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        languageProvider.getLocalizedString('trending_today'),
                        style: TextStyle(
                          fontSize: titleSize,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: w * 0.025,
                          vertical: h * 0.005,
                        ),
                        decoration: BoxDecoration(
                          color: theme.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${trending.take(5).length} ${languageProvider.getLocalizedString('items')}',
                          style: TextStyle(
                            fontSize: smallSize,
                            color: theme.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: h * 0.015),
                  SizedBox(
                    height: h * 0.18,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: trending.take(5).length,
                      itemBuilder: (context, i) {
                        final p = trending[i];
                        final localizedCropName = _getLocalizedCropName(p.crop ?? 'Unknown', languageProvider);
                        final localizedMarketName = _getLocalizedMarketName(p.market ?? 'Unknown Market', languageProvider);
                        final localizedTrend = _getLocalizedTrend(p.trend ?? '→ 0%', languageProvider);
                        
                        return Container(
                          width: w * 0.45,
                          margin: EdgeInsets.only(right: w * 0.03),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: isDark
                                  ? [
                                      Colors.grey.shade800,
                                      Colors.grey.shade900,
                                    ]
                                  : [
                                      Colors.white,
                                      Colors.grey.shade50,
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark ? Colors.grey.shade700 : Colors.grey.shade200,
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(w * 0.04),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    _buildCropImage(p.crop ?? 'Unknown', size: 32),
                                    SizedBox(width: w * 0.02),
                                    Expanded(
                                      child: Text(
                                        localizedCropName,
                                        style: TextStyle(
                                          fontSize: bodySize,
                                          fontWeight: FontWeight.w700,
                                          color: isDark ? Colors.white : Colors.black,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: h * 0.005),
                                Text(
                                  localizedMarketName,
                                  style: TextStyle(
                                    fontSize: smallSize * 0.9,
                                    color: isDark ? Colors.white70 : Colors.grey.shade600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                                const Spacer(),
                                Text(
                                  '${(p.price ?? 0).toStringAsFixed(1)} ${languageProvider.getLocalizedString(p.unit ?? 'ETB/kg')}',
                                  style: TextStyle(
                                    fontSize: titleSize * 0.9,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryGreen,
                                  ),
                                ),
                                SizedBox(height: h * 0.005),
                                Row(
                                  children: [
                                    Icon(
                                      (p.changePercentage ?? 0) > 0 
                                        ? Icons.trending_up 
                                        : (p.changePercentage ?? 0) < 0 
                                          ? Icons.trending_down 
                                          : Icons.horizontal_rule,
                                      color: _getTrendColor(p.changePercentage ?? 0),
                                      size: bodySize,
                                    ),
                                    SizedBox(width: w * 0.01),
                                    Text(
                                      localizedTrend,
                                      style: TextStyle(
                                        color: _getTrendColor(p.changePercentage ?? 0),
                                        fontWeight: FontWeight.w600,
                                        fontSize: bodySize * 0.9,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          /// MARKET LIST HEADER
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(
                left: w * 0.04,
                right: w * 0.04,
                top: h * 0.03,
                bottom: h * 0.01,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    languageProvider.getLocalizedString('market_prices'),
                    style: TextStyle(
                      fontSize: titleSize,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: w * 0.03,
                      vertical: h * 0.005,
                    ),
                    decoration: BoxDecoration(
                      color: theme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${filtered.length} ${languageProvider.getLocalizedString('items')}',
                      style: TextStyle(
                        fontSize: smallSize,
                        color: theme.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          /// MARKET LIST
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final p = filtered[index];
                final localizedCropName = _getLocalizedCropName(p.crop ?? 'Unknown', languageProvider);
                final localizedMarketName = _getLocalizedMarketName(p.market ?? 'Unknown Market', languageProvider);
                final localizedTrend = _getLocalizedTrend(p.trend ?? '→ 0%', languageProvider);
                
                return Container(
                  margin: EdgeInsets.symmetric(
                    horizontal: w * 0.04,
                    vertical: h * 0.006,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [
                              Colors.grey.shade800.withOpacity(0.7),
                              Colors.grey.shade900.withOpacity(0.7),
                            ]
                          : [
                              Colors.white,
                              Colors.grey.shade50,
                            ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? Colors.grey.shade700 : Colors.grey.shade200,
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(isDark ? 0.1 : 0.05),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(w * 0.04),
                    child: Row(
                      children: [
                        // Crop Image
                        _buildCropImage(p.crop ?? 'Unknown', size: 48),
                        
                        SizedBox(width: w * 0.04),
                        
                        // Crop Details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                localizedCropName,
                                style: TextStyle(
                                  fontSize: bodySize,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                              SizedBox(height: h * 0.005),
                              Text(
                                localizedMarketName,
                                style: TextStyle(
                                  fontSize: smallSize,
                                  color: isDark ? Colors.white70 : Colors.grey.shade600,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                              SizedBox(height: h * 0.005),
                              Row(
                                children: [
                                  Icon(
                                    (p.changePercentage ?? 0) > 0 
                                      ? Icons.trending_up 
                                      : (p.changePercentage ?? 0) < 0 
                                        ? Icons.trending_down 
                                        : Icons.horizontal_rule,
                                    color: _getTrendColor(p.changePercentage ?? 0),
                                    size: smallSize * 1.1,
                                  ),
                                  SizedBox(width: w * 0.01),
                                  Text(
                                    localizedTrend,
                                    style: TextStyle(
                                      color: _getTrendColor(p.changePercentage ?? 0),
                                      fontSize: smallSize,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  SizedBox(width: w * 0.02),
                                  Expanded(
                                    child: Text(
                                      _formatUpdateTime(p.updateTime ?? DateTime.now(), languageProvider),
                                      style: TextStyle(
                                        fontSize: smallSize * 0.9,
                                        color: isDark ? Colors.white60 : Colors.grey.shade500,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        
                        // Price
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              (p.price ?? 0).toStringAsFixed(1),
                              style: TextStyle(
                                fontSize: titleSize * 0.9,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                            Text(
                              languageProvider.getLocalizedString(p.unit ?? 'ETB/kg'),
                              style: TextStyle(
                                fontSize: smallSize,
                                color: isDark ? Colors.white70 : Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
              childCount: filtered.length,
            ),
          ),

          // Bottom padding
          SliverToBoxAdapter(
            child: SizedBox(height: h * 0.08),
          ),
        ],
      ),
    );
  }

  Color _getTrendColor(double v) {
    if (v > 0) return Colors.green.shade400;
    if (v < 0) return Colors.red.shade400;
    return Colors.orange.shade400;
  }

  String _formatUpdateTime(DateTime updateTime, LanguageProvider languageProvider) {
    final now = DateTime.now();
    final difference = now.difference(updateTime);
    
    if (difference.inMinutes < 1) {
      return languageProvider.getLocalizedString('just_now');
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} ${languageProvider.getLocalizedString('minutes_ago')}';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} ${languageProvider.getLocalizedString('hours_ago')}';
    } else {
      return '${difference.inDays} ${languageProvider.getLocalizedString('days_ago')}';
    }
  }
}