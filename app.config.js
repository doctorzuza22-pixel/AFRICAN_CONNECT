const fs = require('fs');

module.exports = ({ config }) => {
  const encoded = process.env.GOOGLE_SERVICES_JSON_BASE64;
  if (encoded && !fs.existsSync('./google-services.json')) {
    fs.writeFileSync('./google-services.json', Buffer.from(encoded, 'base64'));
  }
  const hasFirebaseConfig = fs.existsSync('./google-services.json');
  return {
    ...config,
    android: {
      ...config.android,
      ...(hasFirebaseConfig ? { googleServicesFile: './google-services.json' } : {}),
    },
  };
};
