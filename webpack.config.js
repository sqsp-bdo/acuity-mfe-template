const {
  compose,
  getWebpackConfig,
  withManifest,
} = require("@sqs/febs-build-config");

const webpack = require("webpack");
const {
  mergeWithCustomize,
  customizeArray,
  customizeObject,
} = require("webpack-merge");
const path = require("path");

const AppLessLoader = {
  include: [path.resolve(__dirname, "src")],
  test: /\.less$/,
  use: [
    { loader: "style-loader" },
    { loader: "css-loader" },
    {
      loader: "less-loader",
      options: {
        additionalData: `@import "${path.resolve(
          __dirname,
          "src/less/breakpoints.less"
        )}";`,
      },
    },
  ],
};

module.exports = (env, argv) => {
  const { locale } = env;

  const enhancers = [
    withManifest({ locale, projectName: "{{APP_NAME}}" }, argv),
  ];

  const baseConfig = compose(...enhancers)(getWebpackConfig(env, argv));

  const newRules = baseConfig.module.rules.map((rule) => {
    if (
      rule.test?.toString() === /\.less$/.toString() &&
      rule.include?.toString() === [path.resolve(__dirname, "src")].toString()
    ) {
      return AppLessLoader;
    }
    return rule;
  });
  baseConfig.module.rules = newRules;
  baseConfig.module.rules.push({
    test: /\.m?js$/,
    resolve: { fullySpecified: false },
  });

  const isProduction = process.env.ENVIRONMENT === "production";
  const outputFilename = isProduction
    ? `[name].${locale}.[contenthash].js`
    : `[name].${locale}.js`;

  const mergeWithStrategy = mergeWithCustomize({
    customizeArray: customizeArray({ "entry.*": "prepend" }),
    customizeObject: customizeObject({ entry: "prepend" }),
  });

  return mergeWithStrategy(baseConfig, {
    devServer: {
      allowedHosts: "all",
      headers: {
        "Access-Control-Allow-Origin": "https://dev.acuityscheduling.net",
        "Access-Control-Allow-Methods": "GET, POST, PUT, DELETE, PATCH, OPTIONS",
        "Access-Control-Allow-Headers":
          "X-Requested-With, content-type, Authorization",
      },
      port: {{DEV_PORT}},
    },
    devtool: "source-map",
    entry: {
      errorReporter: "./src/utils/errorReporter",
    },
    output: {
      filename: outputFilename,
      chunkFilename: outputFilename,
    },
    plugins: [
      new webpack.EnvironmentPlugin({
        SENTRY_DSN: "",
        SENTRY_ENVIRONMENT: process.env.NODE_ENV || "development",
        SENTRY_RELEASE: "",
      }),
    ],
  });
};
