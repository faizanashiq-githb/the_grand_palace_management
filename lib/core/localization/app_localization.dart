import 'package:flutter/material.dart';

String tr(BuildContext context, String key) {
  final isHindi = Localizations.localeOf(context).languageCode == 'hi';

  if (isHindi) {
    return _hindi[key] ?? key;
  }

  return _english[key] ?? key;
}

const Map<String, String> _english = {
  'Settings': 'Settings',
  'Manage your Grand Palace application':
      'Manage your Grand Palace application',
  'Business Information': 'Business Information',
  'Application': 'Application',
  'Business': 'Business',
  'Rooms': 'Rooms',
  'System': 'System',
  'Guest House Management': 'Guest House Management',

  'Business Details': 'Business Details',
  'View business information': 'View business information',

  'Receipt Settings': 'Receipt Settings',
  'Receipt and PDF information': 'Receipt and PDF information',

  'Google Sheets': 'Google Sheets',
  'Booking database connection': 'Booking database connection',

  'Language': 'Language',
  'Choose Language': 'Choose Language',
  'Current language': 'Current language',
  'English': 'English',
  'Hindi': 'Hindi',
  'English language': 'English language',
  'Hindi language': 'Hindi language',

  'Backup & Restore': 'Backup & Restore',
  'Create and restore complete app backups':
      'Create and restore complete app backups',
  'Create Backup': 'Create Backup',
  'CREATE BACKUP': 'CREATE BACKUP',
  'CREATE BACKUP NOW': 'CREATE BACKUP NOW',
  'CREATING BACKUP...': 'CREATING BACKUP...',
  'Backup Created': 'Backup Created',
  'Your complete Grand Palace data backup has been created in Google Drive.':
      'Your complete Grand Palace data backup has been created in Google Drive.',
  'OPEN BACKUP': 'OPEN BACKUP',
  'DONE': 'DONE',

  'Restore Backup?': 'Restore Backup?',
  'WARNING': 'WARNING',
  'CANCEL': 'CANCEL',
  'RESTORE': 'RESTORE',
  'Restore Complete': 'Restore Complete',
  'The selected backup has been restored successfully.':
      'The selected backup has been restored successfully.',
  'Refresh the app screens to see the restored data.':
      'Refresh the app screens to see the restored data.',
  'No backups found yet.': 'No backups found yet.',
  'Create your first backup using the button below.':
      'Create your first backup using the button below.',
  'LATEST': 'LATEST',
  'Restore this backup': 'Restore this backup',

  'About App': 'About App',
  'Application information': 'Application information',

  'Close': 'Close',

  'Guest House Management System': 'Guest House Management System',

  'Version': 'Version',

  'Could not create backup': 'Could not create backup',
  'Could not restore backup': 'Could not restore backup',
  'Could not load backups': 'Could not load backups',
  'Backup failed.': 'Backup failed.',
  'Restore failed.': 'Restore failed.',
  'Invalid backup file.': 'Invalid backup file.',
  'Invalid server response.': 'Invalid server response.',
  'Server returned HTTP': 'Server returned HTTP',

  'Your booking system is connected to Google Sheets.':
      'Your booking system is connected to Google Sheets.',

  'Bookings, edits, deletions, vendors and payment history are synchronized with the database.':
      'Bookings, edits, deletions, vendors and payment history are synchronized with the database.',

  'Receipts use the Grand Palace logo and business information.':
      'Receipts use the Grand Palace logo and business information.',

  'Manager/proprietor name is not displayed.':
      'Manager/proprietor name is not displayed.',

  'Language set to English.': 'Language set to English.',
};

const Map<String, String> _hindi = {
  'Settings': 'सेटिंग्स',
  'Manage your Grand Palace application':
      'अपने ग्रैंड पैलेस एप्लिकेशन को प्रबंधित करें',
  'Business Information': 'व्यवसाय की जानकारी',
  'Application': 'एप्लिकेशन',
  'Business': 'व्यवसाय',
  'Rooms': 'कमरे',
  'System': 'सिस्टम',
  'Guest House Management': 'गेस्ट हाउस प्रबंधन',

  'Business Details': 'व्यवसाय विवरण',
  'View business information': 'व्यवसाय की जानकारी देखें',

  'Receipt Settings': 'रसीद सेटिंग्स',
  'Receipt and PDF information': 'रसीद और PDF की जानकारी',

  'Google Sheets': 'Google Sheets',
  'Booking database connection': 'बुकिंग डेटाबेस कनेक्शन',

  'Language': 'भाषा',
  'Choose Language': 'भाषा चुनें',
  'Current language': 'वर्तमान भाषा',
  'English': 'English',
  'Hindi': 'हिन्दी',
  'English language': 'अंग्रेज़ी भाषा',
  'Hindi language': 'हिन्दी भाषा',

  'Backup & Restore': 'बैकअप और पुनर्स्थापित करें',
  'Create and restore complete app backups':
      'पूरे ऐप का बैकअप बनाएं और पुनर्स्थापित करें',
  'Create Backup': 'बैकअप बनाएं',
  'CREATE BACKUP': 'बैकअप बनाएं',
  'CREATE BACKUP NOW': 'अभी बैकअप बनाएं',
  'CREATING BACKUP...': 'बैकअप बनाया जा रहा है...',
  'Backup Created': 'बैकअप बनाया गया',
  'Your complete Grand Palace data backup has been created in Google Drive.':
      'आपके पूरे Grand Palace डेटा का बैकअप Google Drive में बना दिया गया है।',
  'OPEN BACKUP': 'बैकअप खोलें',
  'DONE': 'हो गया',

  'Restore Backup?': 'बैकअप पुनर्स्थापित करें?',
  'WARNING': 'चेतावनी',
  'CANCEL': 'रद्द करें',
  'RESTORE': 'पुनर्स्थापित करें',
  'Restore Complete': 'पुनर्स्थापना पूरी हुई',
  'The selected backup has been restored successfully.':
      'चयनित बैकअप सफलतापूर्वक पुनर्स्थापित कर दिया गया है।',
  'Refresh the app screens to see the restored data.':
      'पुनर्स्थापित डेटा देखने के लिए ऐप की स्क्रीन रीफ्रेश करें।',
  'No backups found yet.': 'अभी कोई बैकअप नहीं मिला।',
  'Create your first backup using the button below.':
      'नीचे दिए गए बटन से अपना पहला बैकअप बनाएं।',
  'LATEST': 'नवीनतम',
  'Restore this backup': 'इस बैकअप को पुनर्स्थापित करें',

  'About App': 'ऐप के बारे में',
  'Application information': 'एप्लिकेशन की जानकारी',

  'Close': 'बंद करें',

  'Guest House Management System': 'गेस्ट हाउस प्रबंधन सिस्टम',

  'Version': 'संस्करण',

  'Could not create backup': 'बैकअप नहीं बनाया जा सका',
  'Could not restore backup': 'बैकअप पुनर्स्थापित नहीं किया जा सका',
  'Could not load backups': 'बैकअप लोड नहीं किए जा सके',
  'Backup failed.': 'बैकअप विफल हुआ।',
  'Restore failed.': 'पुनर्स्थापना विफल हुई।',
  'Invalid backup file.': 'अमान्य बैकअप फ़ाइल।',
  'Invalid server response.': 'सर्वर से अमान्य प्रतिक्रिया मिली।',
  'Server returned HTTP': 'सर्वर ने HTTP लौटाया',

  'Your booking system is connected to Google Sheets.':
      'आपका बुकिंग सिस्टम Google Sheets से जुड़ा हुआ है।',

  'Bookings, edits, deletions, vendors and payment history are synchronized with the database.':
      'बुकिंग, बदलाव, हटाई गई बुकिंग, विक्रेता और भुगतान इतिहास डेटाबेस के साथ सिंक्रोनाइज़ होते हैं।',

  'Receipts use the Grand Palace logo and business information.':
      'रसीदों में Grand Palace का लोगो और व्यवसाय की जानकारी उपयोग होती है।',

  'Manager/proprietor name is not displayed.':
      'मैनेजर/प्रोपराइटर का नाम प्रदर्शित नहीं किया जाता।',

  'Language set to English.': 'भाषा English पर सेट की गई।',
};
