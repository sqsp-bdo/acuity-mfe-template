/**
 * Global type declarations for webpack-injected values and module shims.
 */

declare module '*.png' {
  export default '' as string;
}

declare module '*.webp' {
  export default '' as string;
}

/* Webpack injected values */
declare const __BRANCH_NAME__: string;
declare const __BUILD_NUMBER__: string;
declare const __DEV__: string;
declare const __TEST__: string;
declare const __TRANSLATION_LANGUAGE__: string;
declare const __TRANSLATION_LOCALE__: string;

/* PHP-injected bootstrap globals — update shape for your app */
interface Window {
  // {{FEATURE_NAME}}: {
  //   businessId: number;
  //   calendarId: number;
  //   csrfToken: string;
  // };
}
