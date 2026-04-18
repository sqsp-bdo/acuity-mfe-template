import React from 'react';
import { ErrorBoundary } from './ErrorBoundary';
import { Provider } from 'react-redux';
import { store } from './state/store';

export function App() {
  return (
    <ErrorBoundary>
      <Provider store={store}>
        {/* Your app here */}
      </Provider>
    </ErrorBoundary>
  );
}
