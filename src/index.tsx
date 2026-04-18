/// <reference types="webpack-env" />

import 'core-js/stable';
import 'regenerator-runtime/runtime';
import React from 'react';
import { createRoot } from 'react-dom/client';
import { App } from './App';
import { I18nContext } from '@sqs/i18n-react';
import type { SupportedTranslationLocale } from '@sqs/i18n-locale-list';

if (module.hot) {
  module.hot.accept();
}

const rootElement = document.querySelector('#{{MOUNT_ID}}');

if (rootElement) {
  const root = createRoot(rootElement);
  root.render(
    <I18nContext.Provider
      value={{
        translationLocale: __TRANSLATION_LOCALE__ as SupportedTranslationLocale,
        formattingLocale: __TRANSLATION_LOCALE__ as SupportedTranslationLocale,
        cldrLoader: () => {
          // eslint-disable-next-line @typescript-eslint/no-require-imports
          return require('@sqs/i18n-cldr/packs/en.json');
        },
      }}
    >
      <App />
    </I18nContext.Provider>
  );
}
