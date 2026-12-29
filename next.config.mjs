export default {
  experimental: {
    serverActions: { bodySizeLimit: "5mb" },
    staleTimes: { dynamic: 30 }, // going back to a screen seen in the last 30 seconds is instant; saving anything refreshes it
  },
};
