import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:flutter/foundation.dart';

part 'database.g.dart';

@DataClassName('User')
class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get email => text().withLength(min: 6, max: 50)();
  TextColumn get phoneNumber => text().withLength(min: 10, max: 15)();
  TextColumn get shopName => text().withLength(min: 3, max: 50)();
  TextColumn get password => text().withLength(min: 8, max: 100)();
}

@DataClassName('Category')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 50)();
  TextColumn get details => text().withLength(max: 100).nullable()();
  IntColumn get supplierId => integer().references(Suppliers, #id).nullable()();
}

@DataClassName('Product')
class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  RealColumn get sellingPrice => real()();
  RealColumn get purchasedPrice => real()();
  RealColumn get profitPercentage => real()();
  RealColumn get mrp => real()();
  TextColumn get imagePath => text().nullable()();
  TextColumn get category => text()();
  IntColumn get totalQty => integer()();
  IntColumn get alertQty => integer()();
  BoolColumn get sellByUnit => boolean()();
  TextColumn get barcode => text().nullable()();
  DateTimeColumn get expiryDate => dateTime().nullable()();
  IntColumn get expiryAlertDays => integer().nullable()();
  BoolColumn get useBatches => boolean().withDefault(const Constant(false))();

  @override
  List<String> get customConstraints => ['UNIQUE(name)'];
}

@DataClassName('Batch')
class Batches extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get batchNumber => text()();
  IntColumn get quantity => integer()();
  DateTimeColumn get expiryDate => dateTime().nullable()();
  IntColumn get expiryAlertDays => integer().nullable()();
}

@DataClassName('CartItem')
class CartItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get quantity => integer()();
  IntColumn get batchId => integer().references(Batches, #id).nullable()();
}

@DataClassName('Customer')
class Customers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 50)();
  TextColumn get phoneNumber => text().withLength(min: 10, max: 15)();
  TextColumn get email => text().withLength(min: 6, max: 50).nullable()();
  TextColumn get address => text().withLength(min: 1, max: 100).nullable()();
}

@DataClassName('Supplier')
class Suppliers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 50)();
  TextColumn get phoneNumber => text().withLength(min: 10, max: 15)();
  TextColumn get address => text().withLength(min: 1, max: 100).nullable()();
}

@DataClassName('Bill')
class Bills extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get billNo => text().customConstraint('UNIQUE NOT NULL')();
  TextColumn get paidBy => text()();
  RealColumn get amount => real()();
  DateTimeColumn get billDateTime => dateTime()();
  IntColumn get totalItems => integer()();
  TextColumn get userName =>
      text().withLength(min: 3, max: 50).withDefault(const Constant(''))();
  TextColumn get status => text().withDefault(const Constant('completed'))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('BillItem')
class BillItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get billNo => text().references(Bills, #billNo)();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get quantity => integer()();
  RealColumn get unitPrice => real()();
  TextColumn get itemName => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class ProductWithBatches {
  final Product product;
  final List<Batch> batches;

  ProductWithBatches({required this.product, required this.batches});
}

class BillItemWithProduct {
  final BillItem billItem;
  final Product product;

  BillItemWithProduct({required this.billItem, required this.product});
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'pos.sqlite'));
    debugPrint('Database path: ${file.path}');
    return NativeDatabase.createInBackground(file);
  });
}

@DriftDatabase(
  tables: [
    Users,
    Categories,
    Products,
    Batches,
    CartItems,
    Customers,
    Suppliers,
    Bills,
    BillItems,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 12; // Incremented due to supplierId change

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Ensure suppliers table exists
      await customStatement('''
            CREATE TABLE IF NOT EXISTS suppliers (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL CHECK (length(name) >= 1 AND length(name) <= 50),
              phone_number TEXT NOT NULL CHECK (length(phone_number) >= 10 AND length(phone_number) <= 15),
              address TEXT CHECK (length(address) >= 1 AND length(address) <= 100)
            )
          ''');
      // Debug: List all tables in the database
      final tables = await customSelect(
        "SELECT name FROM sqlite_master WHERE type='table'",
      ).get();
      debugPrint(
        'Tables in database: ${tables.map((row) => row.read<String>('name')).toList()}',
      );
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.createTable(cartItems);
      }
      if (from < 3) {
        await m.addColumn(this.products, this.products.useBatches);
        await m.createTable(batches);
        await m.addColumn(cartItems, cartItems.batchId);
      }
      if (from < 4) {
        await m.createTable(customers);
        await m.createTable(bills);
      }
      if (from < 5) {
        await m.addColumn(bills, bills.userName);
      }
      if (from < 6) {
        await m.createTable(billItems);
      }
      if (from < 7) {
        await m.addColumn(bills, bills.status);
      }
      if (from < 8) {
        await m.createTable(Bills() as TableInfo<Table, dynamic>);
        await m.alterTable(
          TableMigration(
            bills,
            columnTransformer: {bills.billNo: bills.billNo.cast<String>()},
          ),
        );
      }
      if (from < 9) {
        await m.createTable(suppliers);
      }
      if (from < 10) {
        await m.createTable(categories);
        await m.alterTable(TableMigration(categories));
      }
      if (from < 11) {
        // Add supplierId as nullable
        await m.addColumn(categories, categories.supplierId);
      }
      if (from < 12) {
        // No action needed since supplierId is already nullable
      }
    },
  );

  // USER
  Future<int> insertUser(UsersCompanion user) async => into(users).insert(user);

  Future<List<User>> getAllUsers() async => select(users).get();

  Future<bool> checkEmailExists(String? email) async {
    if (email == null) return false;
    final query = select(users)..where((tbl) => tbl.email.equals(email));
    final result = await query.get();
    return result.isNotEmpty;
  }

  Future<bool> checkPhoneExists(String? phone) async {
    if (phone == null) return false;
    final query = select(users)..where((tbl) => tbl.phoneNumber.equals(phone));
    final result = await query.get();
    return result.isNotEmpty;
  }

  Future<int> updateUser(User user) async {
    return (update(users)..where((tbl) => tbl.id.equals(user.id))).write(
      UsersCompanion(
        shopName: Value(user.shopName),
        email: Value(user.email),
        phoneNumber: Value(user.phoneNumber),
        password: Value(user.password),
      ),
    );
  }

  Future<int> deleteUser(int id) async =>
      (delete(users)..where((tbl) => tbl.id.equals(id))).go();

  // SUPPLIER
  Future<int> insertSupplier(SuppliersCompanion supplier) async =>
      into(suppliers).insert(supplier);

  Future<List<Supplier>> getAllSuppliers() async => select(suppliers).get();

  Future<int> updateSupplier(Supplier supplier) async {
    return (update(
      suppliers,
    )..where((tbl) => tbl.id.equals(supplier.id))).write(
      SuppliersCompanion(
        name: Value(supplier.name),
        phoneNumber: Value(supplier.phoneNumber),
        address: Value(supplier.address),
      ),
    );
  }

  Future<int> deleteSupplier(int id) async =>
      (delete(suppliers)..where((tbl) => tbl.id.equals(id))).go();

  // CATEGORY
  Future<List<Category>> getAllCategories() async => select(categories).get();

  Future<int> deleteProduct(int id) async {
    return await (delete(products)..where((tbl) => tbl.id.equals(id))).go();
  }

  // PRODUCTS + BATCHES
  Future<int> insertProduct(
    ProductsCompanion product, [
    List<BatchesCompanion> batches = const [],
  ]) async {
    try {
      final id = await into(products).insert(product);
      debugPrint('Inserted product: ${product.name.value} with ID: $id');
      for (var batch in batches) {
        await into(
          batches as TableInfo<Table, dynamic>,
        ).insert(batch.copyWith(productId: Value(id)));
        debugPrint(
          'Inserted batch for product ID: $id, batch: ${batch.batchNumber.value}',
        );
      }
      return id;
    } catch (e) {
      debugPrint('Error inserting product: ${product.name.value}, Error: $e');
      rethrow;
    }
  }

  Future<List<Product>> getAllProducts() async {
    final productList = await select(products).get();
    debugPrint('Fetched ${productList.length} products from database');
    return productList;
  }

  Future<List<Product>> getProductByName(String name) {
    return (select(products)..where((t) => t.name.equals(name))).get();
  }

  Future<List<Batch>> getBatchesForProduct(int productId) async {
    final batchList = await (select(
      batches,
    )..where((t) => t.productId.equals(productId))).get();
    debugPrint(
      'Fetched ${batchList.length} batches for product ID: ${productId}',
    );
    return batchList;
  }

  Future<List<ProductWithBatches>> getProductsWithBatches() async {
    final productList = await select(products).get();
    final result = <ProductWithBatches>[];
    for (final product in productList) {
      final batchList = await (select(
        batches,
      )..where((tbl) => tbl.productId.equals(product.id))).get();
      result.add(
        ProductWithBatches(
          product: product,
          batches: List<Batch>.from(batchList),
        ),
      );
    }
    return result;
  }

  Future<bool> updateProductStock(int productId, int quantityToReduce) async {
    final product = await (select(
      products,
    )..where((tbl) => tbl.id.equals(productId))).getSingleOrNull();
    if (product == null) {
      debugPrint('Product with ID $productId not found');
      return false;
    }

    if (product.useBatches) {
      final batches =
          await (select(this.batches)
                ..where((tbl) => tbl.productId.equals(productId))
                ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)]))
              .get();
      int remainingToReduce = quantityToReduce;

      for (var batch in batches) {
        if (remainingToReduce <= 0) break;
        final batchQty = batch.quantity;
        final reduceBy = remainingToReduce < batchQty
            ? remainingToReduce
            : batchQty;
        await (update(this.batches)..where((tbl) => tbl.id.equals(batch.id)))
            .write(BatchesCompanion(quantity: Value(batchQty - reduceBy)));
        remainingToReduce -= reduceBy;
        debugPrint(
          'Reduced batch ${batch.batchNumber} by $reduceBy, remaining: $remainingToReduce',
        );
      }

      if (remainingToReduce > 0) {
        debugPrint('Insufficient batch stock for product ID $productId');
        return false;
      }
    }

    final newTotalQty = product.totalQty - quantityToReduce;
    if (newTotalQty < 0) {
      debugPrint('Insufficient stock for product ID $productId');
      return false;
    }

    await (update(products)..where((tbl) => tbl.id.equals(productId))).write(
      ProductsCompanion(totalQty: Value(newTotalQty)),
    );
    debugPrint('Updated product ID $productId stock to $newTotalQty');
    return true;
  }

  // CART
  Future<int> insertCartItem(CartItemsCompanion cartItem) =>
      into(cartItems).insert(cartItem);

  Future<List<CartItem>> getAllCartItems() => select(cartItems).get();

  Future<void> updateCartItem(
    int productId,
    int quantity, [
    int? batchId,
  ]) async {
    final existing =
        await (select(cartItems)..where(
              (tbl) =>
                  tbl.productId.equals(productId) &
                  (batchId == null
                      ? tbl.batchId.isNull()
                      : tbl.batchId.equals(batchId)),
            ))
            .getSingleOrNull();

    if (existing != null) {
      await (update(cartItems)..where(
            (tbl) =>
                tbl.productId.equals(productId) &
                (batchId == null
                    ? tbl.batchId.isNull()
                    : tbl.batchId.equals(batchId)),
          ))
          .write(
            CartItemsCompanion(
              quantity: Value(quantity),
              batchId: Value(batchId),
            ),
          );
    } else {
      await into(cartItems).insert(
        CartItemsCompanion(
          productId: Value(productId),
          quantity: Value(quantity),
          batchId: Value(batchId),
        ),
      );
    }
  }

  Future<void> deleteCartItem(int productId, [int? batchId]) async {
    await (delete(cartItems)..where(
          (tbl) =>
              tbl.productId.equals(productId) &
              (batchId == null
                  ? tbl.batchId.isNull()
                  : tbl.batchId.equals(batchId)),
        ))
        .go();
  }

  Future<void> clearCart() => delete(cartItems).go();

  // Customer-related methods
  Future<int> insertCustomer(CustomersCompanion customer) =>
      into(customers).insert(customer);

  Future<List<Customer>> getAllCustomers() => select(customers).get();

  Future<int> updateCustomer(Customer customer, CustomersCompanion customersCompanion) async {
    return await (update(
      customers,
    )..where((tbl) => tbl.id.equals(customer.id))).write(
      CustomersCompanion(
        name: Value(customer.name),
        phoneNumber: Value(customer.phoneNumber),
        email: Value(customer.email),
        address: Value(customer.address),
      ),
    );
  }

  Future<int> deleteCustomer(int id) async {
    return await (delete(customers)..where((tbl) => tbl.id.equals(id))).go();
  }

  // BILLS
  Future<int> insertBill(
    BillsCompanion bill,
    List<BillItemsCompanion> billItems,
  ) async {
    return await transaction(() async {
      for (var item in billItems) {
        final success = await updateProductStock(
          item.productId.value,
          item.quantity.value,
        );
        if (!success) {
          throw Exception(
            'Failed to update stock for product ID ${item.productId.value}',
          );
        }
      }
      final billId = await into(bills).insert(bill);
      for (var item in billItems) {
        await into(this.billItems).insert(
          BillItemsCompanion(
            id: const Value.absent(),
            billNo: item.billNo,
            productId: item.productId,
            quantity: item.quantity,
            unitPrice: item.unitPrice,
            itemName: item.itemName,
          ),
        );
      }
      return billId;
    });
  }

  Future<List<Bill>> getBillsForToday() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(Duration(days: 1));
    return (select(bills)..where(
          (tbl) => tbl.billDateTime.isBetweenValues(startOfDay, endOfDay),
        ))
        .get();
  }

  Future<List<BillItem>> getBillItemsByBillNo(String billNo) async {
    final billItems = await (select(
      this.billItems,
    )..where((tbl) => tbl.billNo.equals(billNo))).get();
    return billItems
        .map(
          (item) => BillItem(
            id: item.id,
            billNo: item.billNo,
            productId: item.productId,
            quantity: item.quantity,
            unitPrice: item.unitPrice,
            itemName: item.itemName,
          ),
        )
        .toList();
  }

  Future<List<Bill>> getBillsByDateRange(DateTime start, DateTime end) async {
    final endOfDay = end.add(Duration(days: 1));
    return (select(
      bills,
    )..where((tbl) => tbl.billDateTime.isBetweenValues(start, endOfDay))).get();
  }

  Future<double> getTotalSalesByDateRange(DateTime start, DateTime end) async {
    final endOfDay = end.add(Duration(days: 1));
    final query = select(bills)
      ..where((tbl) => tbl.billDateTime.isBetweenValues(start, endOfDay));
    final billsList = await query.get();
    double total = 0.0;
    for (final bill in billsList) {
      total += bill.amount;
    }
    return total;
  }

  Future<List<BillItemWithProduct>> getBillItemsWithProductsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final endOfDay = end.add(Duration(days: 1));
    final query = select(billItems).join([
      innerJoin(products, products.id.equalsExp(billItems.productId)),
      innerJoin(bills, bills.billNo.equalsExp(billItems.billNo)),
    ])..where(bills.billDateTime.isBetweenValues(start, endOfDay));

    final rows = await query.get();
    return rows.map((row) {
      return BillItemWithProduct(
        billItem: row.readTable(billItems),
        product: row.readTable(products),
      );
    }).toList();
  }

  Future<List<Bill>> getPendingBills() async {
    return (select(bills)..where((tbl) => tbl.status.equals('pending'))).get();
  }
}