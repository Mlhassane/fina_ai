class SmartData {
  static const Map<String, String> keywordToEmoji = {
    // Alimentation / Food
    'pizza': '🍕', 'burger': '🍔', 'kfc': '🍗', 'mcdonalds': '🍟', 'resto': '🍽️',
    'pains': '🥖', 'lait': '🥛', 'epicerie': '🛒', 'market': '🛒', 'marché': '🧺',
    'supermarché': '🏢', 'carrefour': '🛒', 'auchan': '🛒', 'casino': '🛒',
    'fruits': '🍎', 'legumes': '🥦', 'viande': '🥩', 'poisson': '🐟',
    'chocolat': '🍫', 'glace': '🍦', 'cafe': '☕', 'coffee': '☕', 'the': '🍵',
    'restaurant': '🍴', 'déjeuner': '🍱', 'dîner': '🍛', 'petit-déj': '🥐',
    'garba': '🐟', 'tchep': '🍚', 'alloco': '🍌', 'maquis': '🍺', 'chawarma': '🌯',
    'boulangerie': '🥖', 'patisserie': '🍰', 'brioche': '🥐', 'croissant': '🥐',
    'jus': '🧃', 'soda': '🥤', 'coca': '🥤',

    // Transport
    'uber': '🚕', 'taxi': '🚖', 'bolt': '🚕', 'yango': '🚕', 'heetch': '🚕',
    'carbury': '⛽', 'essence': '⛽', 'pétrole': '⛽', 'gasoil': '⛽', 'station': '⛽',
    'bus': '🚌', 'train': '🚆', 'metro': '🚇', 'vol': '✈️', 'avion': '✈️',
    'billet': '🎟️', 'parking': '🅿️', 'peage': '🛣️', 'reparation': '🔧',
    'moto': '🏍️', 'velo': '🚲', 'vtt': '🚲', 'scooter': '🛵', 'gbaka': '🚐',
    'woro-woro': '🚕', 'dem': '🚌', 'car': '🚌',

    // Shopping & Mode
    'habits': '👕', 'vetements': '👗', 'chaussures': '👟', 'baskets': '👟',
    'montre': '⌚', 'bijou': '💍', 'sac': '👜', 'cadeau': '🎁', 
    'amazon': '📦', 'jumia': '📦', 'alibaba': '📦', 'boutique': '🛍️',
    'maquillage': '💄', 'parfum': '🧴', 'cosmetique': '💅', 'tissus': '🧵',
    'tailleur': '✂️', 'friperie': '👕', 'shein': '👗', 'zara': '🛍️',

    // Home / Factures / African Context
    'loyer': '🏠', 'eau': '🚰', 'electricite': '⚡', 'senelec': '⚡', 'sde': '🚰',
    'cie': '⚡', 'sodeci': '🚰', 'ste': '⚡', 'sonetel': '📞', 'canal+': '📺',
    'dstv': '📺', 'netflix': '🎬', 'internet': '🌐', 'wifi': '📶',
    'forfait': '📱', 'credit': '📲', 'recharge': '🔋', 'abonnement': '📅',
    'orange': '🧡', 'mtn': '💛', 'moov': '💙', 'wave': '🌊', 'airtel': '❤️',
    'canalbox': '🌐', 'fibre': '🌐', 'assurance': '🛡️',

    // Fun / Loisirs
    'cine': '🎬', 'cinema': '🍿', 'film': '🎞️', 'fête': '🥳', 'party': '🎉',
    'biere': '🍺', 'vin': '🍷', 'bar': '🍸', 'boite': '💃', 'plage': '🏖️',
    'vacances': '🏝️', 'hotel': '🏨', 'jeux': '🎮', 'gaming': '🕹️',
    'sport': '⚽', 'foot': '⚽', 'basket': '🏀', 'gym': '💪', 'fitness': '🏋️',
    'concert': '🎤', 'festival': '🎪', 'soiree': '🕺', 'piscine': '🏊',

    // Money / Salary / Business
    'salaire': '💰', 'paye': '💵', 'virement': '🏦', 'argent': '🤑',
    'bonus': '💎', 'dividende': '📈', 'bourse': '💹', 'crypto': '🪙',
    'remboursement': '💸', 'pret': '🤝', 'dette': '📉', 'epargne': '🏦',
    'tontine': '🔄', 'biz': '💼', 'projet': '🚀', 'investissement': '📊',

    // Santé / Health / Education
    'docteur': '👨‍⚕️', 'hopital': '🏥', 'pharmacie': '💊', 'medicament': '💊',
    'dentiste': '🦷', 'spa': '🧖', 'massage': '💆', 'clinique': '⚕️',
    'ecole': '🏫', 'scolarite': '📚', 'livre': '📖', 'formation': '🎓',
    'cours': '📝', 'universite': '🎓',
  };

  static const Map<String, String> keywordToGroup = {
    // Transport
    'uber': 'transport', 'taxi': 'transport', 'bolt': 'transport', 'yango': 'transport',
    'essence': 'transport', 'bus': 'transport', 'train': 'transport', 'vol': 'transport',
    'peage': 'transport', 'moto': 'transport', 'gbaka': 'transport', 'woro-woro': 'transport',
    'station': 'transport', 'avion': 'transport', 'carbury': 'transport',

    // Food
    'pizza': 'food', 'burger': 'food', 'resto': 'food', 'restaurant': 'food', 
    'marché': 'food', 'supermarché': 'food', 'epicerie': 'food', 'auchan': 'food',
    'carrefour': 'food', 'jumia food': 'food', 'kfc': 'food', 'garba': 'food',
    'tchep': 'food', 'alloco': 'food', 'maquis': 'food', 'chawarma': 'food',
    'boulangerie': 'food', 'fruit': 'food', 'legume': 'food', 'viande': 'food',

    // Home / Factures
    'loyer': 'home', 'water': 'home', 'electricity': 'home', 'senelec': 'home', 
    'sde': 'home', 'cie': 'home', 'sodeci': 'home', 'canal+': 'home',
    'wifi': 'home', 'internet': 'home', 'netflix': 'home', 'forfait': 'home',
    'recharge': 'home', 'orange': 'home', 'mtn': 'home', 'moov': 'home',
    'wave': 'home', 'assurance': 'home', 'fibre': 'home',

    // Shopping
    'vetement': 'shopping', 'habit': 'shopping', 'chaussures': 'shopping',
    'boutique': 'shopping', 'amazon': 'shopping', 'zara': 'shopping',
    'parfum': 'shopping', 'maquillage': 'shopping', 'cadeau': 'shopping',

    // Fun & Others
    'cine': 'fun', ' cinema': 'fun', 'fete': 'fun', 'party': 'fun', 'jeu': 'fun',
    'sport': 'fun', 'gym': 'fun', 'plage': 'fun', 'vacance': 'fun', 'bar': 'fun',
    'concert': 'fun', 'hotel': 'fun',

    // Health & Education
    'hopital': 'health', 'pharmacie': 'health', 'medicament': 'health',
    'docteur': 'health', 'dentiste': 'health', 'ecole': 'education',
    'scolarite': 'education', 'livre': 'education', 'formation': 'education',

    // Money / Income
    'salaire': 'salary', 'paye': 'salary', 'virement': 'salary', 'bonus': 'salary',
    'tontine': 'salary', 'biz': 'salary', 'remboursement': 'salary', 'crypto': 'salary',
  };
}
