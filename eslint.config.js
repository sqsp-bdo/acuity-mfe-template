const squarespaceConfig = require("@sqs/eslint-config-flat");
const rtlPlugin = require("eslint-plugin-testing-library");

module.exports = [
  {
    name: "Project Specific Ignore Patterns",
    ignores: ["node_modules", "dist"],
  },
  ...squarespaceConfig,
  rtlPlugin.configs["flat/react"],
  {
    name: "Squarespace Specific Rules",
    ignores: ["**/__tests__/*", "**/__mocks__/*", "**/*.test.*", "**/*.spec.*"],
    rules: {
      "sqs-eslint-plugin/i18n-valid-project": [
        "error",
        {
          allow: ["{{APP_NAME}}"],
        },
      ],
    },
  },
  {
    name: "Allow require() in cjs files",
    files: [
      "*.cjs",
      "eslint.config.js",
      "webpack.config.js",
      "febs.config.js",
      "jest.config.js",
      "config/**",
    ],
    rules: {
      "@typescript-eslint/no-require-imports": "off",
    },
  },
  {
    name: "Global Variables",
    languageOptions: {
      globals: {
        __DEV__: "readonly",
        __TRANSLATION_LOCALE__: "readonly",
      },
    },
  },
];
