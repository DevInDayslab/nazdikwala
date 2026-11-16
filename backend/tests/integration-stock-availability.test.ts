import assert from "node:assert/strict";
import test from "node:test";

import { CatalogRepository } from "../src/repositories/catalog.repository.js";

test("isProductAvailable treats Billing Baba zero available_to_sell as unavailable", () => {
  const repo = new CatalogRepository(null as never);
  const product = {
    isAvailable: true,
  } as Parameters<CatalogRepository["isProductAvailable"]>[0];
  const stock = {
    isAvailable: true,
    quantity: 10,
    availableToSellQuantity: "0.0000",
  } as Parameters<CatalogRepository["isProductAvailable"]>[1];

  assert.equal(repo.isProductAvailable(product, stock), false);
});

test("isProductAvailable allows positive Billing Baba available_to_sell", () => {
  const repo = new CatalogRepository(null as never);
  const product = {
    isAvailable: true,
  } as Parameters<CatalogRepository["isProductAvailable"]>[0];
  const stock = {
    isAvailable: true,
    quantity: 0,
    availableToSellQuantity: "3.5000",
  } as Parameters<CatalogRepository["isProductAvailable"]>[1];

  assert.equal(repo.isProductAvailable(product, stock), true);
});