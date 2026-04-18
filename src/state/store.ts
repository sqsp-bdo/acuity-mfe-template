import { configureStore } from '@reduxjs/toolkit';

const createStore = () => {
  return configureStore({
    reducer: {
      // Add your slices here
    },
  });
};

export type StoreType = ReturnType<typeof createStore>;
export type RootState = ReturnType<StoreType['getState']>;
export type AppDispatch = StoreType['dispatch'];

export const store = createStore();
