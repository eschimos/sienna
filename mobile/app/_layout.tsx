import { Slot } from "expo-router";

// Without a root layout expo-router wraps the screen in its own uncoloured safe area, which shows as white bands.
export default function RootLayout() {
  return <Slot />;
}
