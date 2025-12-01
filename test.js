#!/usr/bin/env node
const { execSync } = require("child_process");
const axios = require("axios");

const KUBE_CONTEXT = "eks-admin";
const APP_LABEL = "xyz-demo";

try {
  console.log("Checking pods status...");
  const pods = execSync(
    `kubectl get pods -l app=${APP_LABEL} --context ${KUBE_CONTEXT} -o json`
  ).toString();

  const podData = JSON.parse(pods);
  const notReady = podData.items.filter(
    (p) => p.status.phase !== "Running" || p.status.containerStatuses.some(c => !c.ready)
  );

  if (notReady.length > 0) {
    console.error("Some pods are not ready:", notReady.map(p => p.metadata.name));
    process.exit(1);
  }
  console.log("All pods are running and ready ✅");

  console.log("Checking service external URL...");
  const svc = execSync(
    `kubectl get svc ${APP_LABEL}-service --context ${KUBE_CONTEXT} -o json`
  ).toString();
  const svcData = JSON.parse(svc);
  const externalHost = svcData.status.loadBalancer?.ingress?.[0]?.hostname;

  if (!externalHost) {
    console.error("Service does not have an external LoadBalancer URL yet.");
    process.exit(1);
  }
  console.log("Service external URL:", externalHost);

  console.log("Testing HTTP endpoint...");
  axios.get(`http://${externalHost}`)
    .then((res) => {
      const data = res.data;
      if (
        data.message === "Automate all the things!" &&
        typeof data.timestamp === "number"
      ) {
        console.log("Endpoint returned correct JSON ✅");
      } else {
        console.error("Unexpected JSON:", data);
        process.exit(1);
      }
    })
    .catch((err) => {
      console.error("Error reaching service:", err.message);
      process.exit(1);
    });

} catch (err) {
  console.error("Test failed:", err.message);
  process.exit(1);
}
