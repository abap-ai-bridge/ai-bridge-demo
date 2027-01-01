"! Sets up the demo scenarios of docs/scenarios.md: configuration and sample data. Start with F9 in ADT.
"! Everything is invented. Running it again writes the same rows again. The demo of ZCL_AIB_DEMO_SETUP is not touched.
"! No COMMIT: the installation kit commits itself, in ADT the end of the program does.
CLASS zcl_aib_scenario_setup DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
    TYPES:
      tt_item     TYPE STANDARD TABLE OF zaib_demo_item WITH EMPTY KEY,
      tt_stock    TYPE STANDARD TABLE OF zaib_demo_stock WITH EMPTY KEY,
      tt_purchase TYPE STANDARD TABLE OF zaib_demo_purch WITH EMPTY KEY,
      tt_invoice  TYPE STANDARD TABLE OF zaib_demo_inv WITH EMPTY KEY,
      tt_expense  TYPE STANDARD TABLE OF zaib_demo_exp WITH EMPTY KEY.
    "! One line per tool, a line with ERROR if something is wrong
    METHODS write_config RETURNING VALUE(result) TYPE string_table.
    METHODS write_demo_data.
    " The sample data, also for the tests: they check the answers promised in docs/scenarios.md
    METHODS order_items RETURNING VALUE(result) TYPE tt_item.
    METHODS stock RETURNING VALUE(result) TYPE tt_stock.
    METHODS purchases RETURNING VALUE(result) TYPE tt_purchase.
    METHODS invoices RETURNING VALUE(result) TYPE tt_invoice.
    METHODS expenses RETURNING VALUE(result) TYPE tt_expense.
  PRIVATE SECTION.
    CONSTANTS:
      BEGIN OF scenario, " access point and toolset have the same name
        supply  TYPE zaib_access-access_id VALUE 'DEMO_SUPPLY',
        expense TYPE zaib_access-access_id VALUE 'DEMO_EXPENSE',
        invoice TYPE zaib_access-access_id VALUE 'DEMO_INVOICE',
      END OF scenario.
    METHODS write_access_points.
    METHODS write_supply RETURNING VALUE(result) TYPE string_table.
    METHODS write_expense RETURNING VALUE(result) TYPE string_table.
    METHODS write_invoice RETURNING VALUE(result) TYPE string_table.
    METHODS write_invoice_check RETURNING VALUE(result) TYPE string.
    "! Used when somebody sets the language of an access point to German
    METHODS write_german_texts.
ENDCLASS.
CLASS zcl_aib_scenario_setup IMPLEMENTATION.
  METHOD if_oo_adt_classrun~main.
    write_demo_data( ).
    LOOP AT write_config( ) INTO DATA(line).
      out->write( line ).
    ENDLOOP.
    out->write( `Users also need ZAIB_DPLNT (plant) or ZAIB_DCOST (cost center) with ACTVT 03 to see data.` ).
  ENDMETHOD.

  METHOD write_config.
    write_access_points( ).
    APPEND LINES OF write_supply( ) TO result.
    APPEND LINES OF write_expense( ) TO result.
    APPEND LINES OF write_invoice( ) TO result.
    write_german_texts( ).
  ENDMETHOD.

  METHOD write_access_points.
    DATA access_points TYPE STANDARD TABLE OF zaib_access WITH EMPTY KEY.
    DATA toolsets TYPE STANDARD TABLE OF zaib_toolset WITH EMPTY KEY.
    access_points = VALUE #( status = zif_aib_catalog=>status-released langu = 'E' calls_per_min = 30
      ( access_id    = scenario-supply
        description  = 'Demo: can we deliver on time?'
        instructions = `Answers whether a sales order can be delivered on time. First read the order items, then the free ` &&
                       `stock and the purchase orders of the same materials in the same plant. Stock counts first, then ` &&
                       `the open quantity of purchase orders from their confirmed date on. An item is on time if stock ` &&
                       `and open quantities confirmed up to the requested date cover it. Name for every late item the ` &&
                       `missing quantity, the purchase order and the days of delay. If no purchase order covers the ` &&
                       `rest, say so. Never guess a date.` )
      ( access_id    = scenario-expense
        description  = 'Demo: expenses by cost center'
        instructions = `Answers questions about expenses. The tools return only cost centers that the user may see, and ` &&
                       `they do not tell whether there are others. Always name the cost centers in your answer and never ` &&
                       `call a sum the total of the company. Use the totals for sums. Use the single postings only if the ` &&
                       `question needs them, and say so if you do not have that tool.` )
      ( access_id    = scenario-invoice
        description  = 'Demo: check supplier invoices'
        instructions = `Explains the check of supplier invoices. The tool demo_invoice_check decides whether an invoice ` &&
                       `passes, do not judge or calculate yourself. Explain its findings in simple words and suggest whom ` &&
                       `to ask: the purchasing department for price, currency and purchase order, the warehouse for the ` &&
                       `quantity, the supplier if a delivery was invoiced twice. The tools change and block nothing.` ) ).
    MODIFY zaib_access FROM TABLE @access_points.
    toolsets = VALUE #( status = zif_aib_catalog=>status-released
      ( toolset = scenario-supply description = 'Demo: order items, stock and purchase orders' )
      ( toolset = scenario-expense description = 'Demo: expense totals and postings' )
      ( toolset = scenario-invoice description = 'Demo: supplier invoices and their check' ) ).
    MODIFY zaib_toolset FROM TABLE @toolsets.
  ENDMETHOD.

  METHOD write_supply.
    DATA(setup) = NEW zcl_aib_view_setup( ).
    APPEND setup->write( VALUE #(
      access_id   = scenario-supply
      toolset     = scenario-supply
      tool_name   = 'demo_order_items'
      view        = 'ZC_AIB_DEMOORDERITEM'
      description = 'Returns the items of a sales order still to deliver, with plant, material, quantity and requested date.'
      fields      = VALUE #(
        ( field_name = 'SalesOrder' json_name = 'salesOrder' role = 'R' is_alpha = 'X' text = 'Sales order number' )
        ( field_name = 'Item' json_name = 'item' is_alpha = 'X' text = 'Item number' )
        ( field_name = 'Plant' json_name = 'plant' text = 'Plant that delivers the item' )
        ( field_name = 'Material' json_name = 'material' text = 'Material number' )
        ( field_name = 'Quantity' json_name = 'quantity' text = 'Quantity to deliver in pieces' )
        ( field_name = 'RequestedDate' json_name = 'requestedDate' text = 'Date the customer asked for' ) ) ) ) TO result.
    APPEND setup->write( VALUE #(
      access_id   = scenario-supply
      toolset     = scenario-supply
      tool_name   = 'demo_stock'
      view        = 'ZC_AIB_DEMOSTOCK'
      description = 'Returns the free stock of materials per plant. Stock that is reserved for other orders is not included.'
      fields      = VALUE #(
        ( field_name = 'Material' json_name = 'material' role = 'R' filter_kind = 'L' text = 'Material number in upper case' )
        ( field_name = 'Plant' json_name = 'plant' role = 'O' text = 'Plant' )
        ( field_name = 'MaterialText' json_name = 'materialText' text = 'Name of the material' )
        ( field_name = 'FreeQuantity' json_name = 'freeQuantity' text = 'Free stock in pieces' ) ) ) ) TO result.
    APPEND setup->write( VALUE #(
      access_id   = scenario-supply
      toolset     = scenario-supply
      tool_name   = 'demo_purchase_orders'
      view        = 'ZC_AIB_DEMOPURCHASE'
      description = 'Returns the purchase orders of materials with the open quantity and the date the supplier confirmed.'
      fields      = VALUE #(
        ( field_name = 'Material' json_name = 'material' role = 'R' filter_kind = 'L' text = 'Material number in upper case' )
        ( field_name = 'Plant' json_name = 'plant' role = 'O' text = 'Plant that receives the goods' )
        ( field_name = 'PurchaseOrder' json_name = 'purchaseOrder' text = 'Purchase order number' )
        ( field_name = 'Item' json_name = 'item' is_alpha = 'X' text = 'Item number' )
        ( field_name = 'Supplier' json_name = 'supplier' is_alpha = 'X' text = 'Supplier number' )
        ( field_name = 'OpenQuantity' json_name = 'openQuantity'
          text = 'Pieces still to come, 0 if everything was received' )
        ( field_name = 'ConfirmedDate' json_name = 'confirmedDate' role = 'O' filter_kind = 'R'
          text = 'Delivery date confirmed by the supplier' ) ) ) ) TO result.
  ENDMETHOD.

  METHOD write_expense.
    DATA(setup) = NEW zcl_aib_view_setup( ).
    APPEND setup->write( VALUE #(
      access_id   = scenario-expense
      toolset     = scenario-expense
      tool_name   = 'demo_expense_totals'
      view        = 'ZC_AIB_DEMOEXPENSETOTAL'
      description = 'Returns expense totals per cost center, month and expense type, only for cost centers the user may see.'
      fields      = VALUE #(
        ( field_name = 'CostCenter' json_name = 'costCenter' role = 'O' text = 'Cost center' )
        ( field_name = 'Period' json_name = 'period' role = 'R' filter_kind = 'R' text = 'Month as YYYYMM, for example 202611' )
        ( field_name = 'ExpenseType' json_name = 'expenseType' role = 'O' text = 'TRAVEL, TRAINING or SOFTWARE' )
        ( field_name = 'PostingCount' json_name = 'postingCount' text = 'Number of postings' )
        ( field_name = 'TotalAmount' json_name = 'totalAmount' text = 'Sum as a decimal number, see currency' )
        ( field_name = 'Currency' json_name = 'currency' text = 'Currency' ) ) ) ) TO result.
    APPEND setup->write( VALUE #(
      access_id   = scenario-expense
      toolset     = scenario-expense
      tool_name   = 'demo_expense_postings'
      view        = 'ZC_AIB_DEMOEXPENSE'
      description = 'Returns the single expense postings of one cost center. For sums use demo_expense_totals.'
      fields      = VALUE #(
        ( field_name = 'CostCenter' json_name = 'costCenter' role = 'R' text = 'Cost center' )
        ( field_name = 'Period' json_name = 'period' role = 'R' filter_kind = 'R' text = 'Month as YYYYMM, for example 202611' )
        ( field_name = 'ExpenseType' json_name = 'expenseType' role = 'O' text = 'TRAVEL, TRAINING or SOFTWARE' )
        ( field_name = 'Posting' json_name = 'posting' is_alpha = 'X' text = 'Number of the posting' )
        ( field_name = 'Amount' json_name = 'amount' text = 'Amount as a decimal number, see currency' )
        ( field_name = 'Currency' json_name = 'currency' text = 'Currency' )
        ( field_name = 'PostingText' json_name = 'postingText' text = 'What the money was spent on' ) ) ) ) TO result.
  ENDMETHOD.

  METHOD write_invoice.
    APPEND NEW zcl_aib_view_setup( )->write( VALUE #(
      access_id   = scenario-invoice
      toolset     = scenario-invoice
      tool_name   = 'demo_invoice_search'
      view        = 'ZC_AIB_DEMOINVOICE'
      description = 'Finds the invoice items of a supplier. Only demo_invoice_check says whether an invoice is right.'
      fields      = VALUE #(
        ( field_name = 'Supplier' json_name = 'supplier' role = 'R' is_alpha = 'X' text = 'Supplier number' )
        ( field_name = 'Invoice' json_name = 'invoice' is_alpha = 'X' text = 'Invoice number' )
        ( field_name = 'Item' json_name = 'item' is_alpha = 'X' text = 'Item number' )
        ( field_name = 'InvoiceDate' json_name = 'invoiceDate' role = 'O' filter_kind = 'R' text = 'Invoice date' )
        ( field_name = 'PurchaseOrder' json_name = 'purchaseOrder' text = 'Purchase order the supplier refers to' )
        ( field_name = 'Quantity' json_name = 'quantity' text = 'Invoiced quantity in pieces' )
        ( field_name = 'NetPrice' json_name = 'netPrice' text = 'Net price per piece as a decimal number, see currency' )
        ( field_name = 'Currency' json_name = 'currency' text = 'Currency' ) ) ) ) TO result.
    APPEND write_invoice_check( ) TO result.
  ENDMETHOD.

  METHOD write_invoice_check.
    " A tool with its own code has no fields, so ZCL_AIB_VIEW_SETUP cannot write it
    DATA(tool) = VALUE zaib_tool(
      tool_name   = 'demo_invoice_check'
      toolset     = scenario-invoice
      class_name  = 'ZCL_AIB_SCENARIO_TOOLS'
      source      = zcl_aib_scenario_tools=>source_of-invoice_check
      status      = zif_aib_catalog=>status-released
      max_rows    = 1
      description = 'Checks one supplier invoice against purchase order and goods receipt and explains every deviation.' ).
    TRY.
        NEW zcl_aib_tool_check( )->check( tool = tool fields = VALUE #( ) ).
      CATCH zcx_aib_tool INTO DATA(error).
        result = |ERROR, { tool-tool_name } is not written: { error->get_text( ) }|.
        RETURN.
    ENDTRY.
    " INSERT, not MODIFY: the table has only key fields. An existing row just sets sy-subrc = 4.
    INSERT zaib_acc_toolset FROM @( VALUE #( access_id = scenario-invoice toolset = scenario-invoice ) ).
    MODIFY zaib_tool FROM @tool.
    result = |{ tool-tool_name } is registered at access point { scenario-invoice }.|.
  ENDMETHOD.

  METHOD write_german_texts.
    DATA texts TYPE STANDARD TABLE OF zaib_tool_text WITH EMPTY KEY.
    texts = VALUE #( langu = 'D'
      ( tool_name   = 'demo_order_items'
        description = 'Liefert die offenen Positionen eines Kundenauftrags mit Werk, Material, Menge und Wunschdatum.' )
      ( tool_name   = 'demo_stock'
        description = 'Liefert den freien Bestand von Materialien je Werk, ohne reservierten Bestand.' )
      ( tool_name   = 'demo_purchase_orders'
        description = 'Liefert die Bestellungen zu Materialien mit offener Menge und bestätigtem Liefertermin.' )
      ( tool_name   = 'demo_expense_totals'
        description = 'Liefert Summen der Ausgaben je Kostenstelle, Monat und Art, nur für erlaubte Kostenstellen.' )
      ( tool_name   = 'demo_expense_postings'
        description = 'Liefert die einzelnen Ausgaben einer Kostenstelle. Für Summen demo_expense_totals verwenden.' )
      ( tool_name   = 'demo_invoice_search'
        description = 'Findet die Rechnungspositionen eines Lieferanten. Ob eine Rechnung stimmt, sagt nur demo_invoice_check.' )
      ( tool_name   = 'demo_invoice_check'
        description = 'Prüft eine Lieferantenrechnung gegen Bestellung und Wareneingang und erklärt jede Abweichung.' ) ).
    MODIFY zaib_tool_text FROM TABLE @texts.
  ENDMETHOD.

  METHOD write_demo_data.
    DATA(order_items) = order_items( ).
    DATA(stock) = stock( ).
    DATA(purchases) = purchases( ).
    DATA(invoices) = invoices( ).
    DATA(expenses) = expenses( ).
    MODIFY zaib_demo_item FROM TABLE @order_items.
    MODIFY zaib_demo_stock FROM TABLE @stock.
    MODIFY zaib_demo_purch FROM TABLE @purchases.
    MODIFY zaib_demo_inv FROM TABLE @invoices.
    MODIFY zaib_demo_exp FROM TABLE @expenses.
  ENDMETHOD.

  METHOD order_items.
    result = VALUE #(
      " 3001: pumps from stock, the seals come six days too late
      sales_order = '0000003001' plant = '1000' requested_date = '20270212'
      ( item = '000010' material = 'PUMP-100' quantity = 10 )
      ( item = '000020' material = 'SEAL-20' quantity = 30 )
      " 3002: nothing in stock, but the purchase order comes in time
      sales_order = '0000003002' plant = '1000' requested_date = '20270215'
      ( item = '000010' material = 'MOTOR-7' quantity = 8 )
      " 3003 in the other plant: five valves are not even ordered
      sales_order = '0000003003' plant = '2000' requested_date = '20270310'
      ( item = '000010' material = 'VALVE-3' quantity = 20 )
      ( item = '000020' material = 'PUMP-100' quantity = 2 ) ).
  ENDMETHOD.

  METHOD stock.
    result = VALUE #(
      plant = '1000'
      ( material = 'PUMP-100' material_text = 'Centrifugal pump' free_quantity = 25 )
      ( material = 'SEAL-20' material_text = 'Shaft seal' free_quantity = 5 )
      ( material = 'MOTOR-7' material_text = 'Electric motor 7 kW' free_quantity = 0 )
      plant = '2000'
      ( material = 'PUMP-100' material_text = 'Centrifugal pump' free_quantity = 3 )
      ( material = 'VALVE-3' material_text = 'Ball valve' free_quantity = 0 ) ).
  ENDMETHOD.

  METHOD purchases.
    result = VALUE #( item = '000010' currency = 'EUR'
      " Received at least in part, for the invoice check
      plant = '1000'
      ( purchase_order = '4500000001' material = 'PUMP-100' supplier = '0000005001' order_quantity = 50
        received_quantity = 50 confirmed_date = '20261120' net_price = '180.00' )
      ( purchase_order = '4500000002' material = 'FILTER-4' supplier = '0000005001' order_quantity = 200
        received_quantity = 120 confirmed_date = '20261210' net_price = '9.80' )
      ( purchase_order = '4500000004' material = 'MOTOR-9' supplier = '0000005002' order_quantity = 5
        received_quantity = 5 confirmed_date = '20261204' net_price = '420.00' )
      plant = '2000'
      ( purchase_order = '4500000003' material = 'VALVE-3' supplier = '0000005003' order_quantity = 60
        received_quantity = 60 confirmed_date = '20261127' net_price = '22.00' )
      " Still to come, for the delivery question
      plant = '1000'
      ( purchase_order = '4500000011' material = 'SEAL-20' supplier = '0000005001' order_quantity = 100
        received_quantity = 0 confirmed_date = '20270218' net_price = '4.50' )
      ( purchase_order = '4500000012' material = 'MOTOR-7' supplier = '0000005002' order_quantity = 10
        received_quantity = 0 confirmed_date = '20270210' net_price = '310.00' )
      plant = '2000'
      ( purchase_order = '4500000013' material = 'VALVE-3' supplier = '0000005003' order_quantity = 40
        received_quantity = 25 confirmed_date = '20270301' net_price = '22.00' ) ).
  ENDMETHOD.

  METHOD invoices.
    result = VALUE #( item = '000010' purchase_order_item = '000010' currency = 'EUR'
      " Correct
      ( invoice = '0000090001' plant = '1000' supplier = '0000005001' invoice_date = '20261125'
        purchase_order = '4500000001' quantity = 50 net_price = '180.00' )
      " 200 charged, 120 received
      ( invoice = '0000090002' plant = '1000' supplier = '0000005001' invoice_date = '20261214'
        purchase_order = '4500000002' quantity = 200 net_price = '9.80' )
      " Price 10 percent above the purchase order
      ( invoice = '0000090003' plant = '1000' supplier = '0000005002' invoice_date = '20261207'
        purchase_order = '4500000004' quantity = 5 net_price = '462.00' )
      " Correct, and then the same delivery again
      ( invoice = '0000090004' plant = '2000' supplier = '0000005003' invoice_date = '20261201'
        purchase_order = '4500000003' quantity = 60 net_price = '22.00' )
      ( invoice = '0000090005' plant = '2000' supplier = '0000005003' invoice_date = '20261215'
        purchase_order = '4500000003' quantity = 60 net_price = '22.00' )
      " Purchase order does not exist
      ( invoice = '0000090006' plant = '1000' supplier = '0000005001' invoice_date = '20261216'
        purchase_order = '4500009999' quantity = 12 net_price = '35.00' ) ).
  ENDMETHOD.

  METHOD expenses.
    " Travel in the last quarter of 2026: 4100 2500.00, 4200 2599.50, 4300 700.00, together 5799.50
    result = VALUE #( currency = 'EUR'
      ( posting = '0000007001' cost_center = '4100' posting_period = '202610' expense_type = 'TRAVEL' amount = '1240.00'
        posting_text = 'Trade fair, train and hotel' )
      ( posting = '0000007002' cost_center = '4100' posting_period = '202611' expense_type = 'TRAVEL' amount = '860.50'
        posting_text = 'Customer visit, rental car and hotel' )
      ( posting = '0000007003' cost_center = '4100' posting_period = '202612' expense_type = 'TRAVEL' amount = '399.50'
        posting_text = 'Customer visit, train' )
      ( posting = '0000007004' cost_center = '4100' posting_period = '202612' expense_type = 'TRAINING' amount = '1500.00'
        posting_text = 'Negotiation course' )
      ( posting = '0000007005' cost_center = '4200' posting_period = '202610' expense_type = 'TRAVEL' amount = '430.00'
        posting_text = 'Service visit, rental car' )
      ( posting = '0000007006' cost_center = '4200' posting_period = '202611' expense_type = 'SOFTWARE' amount = '990.00'
        posting_text = 'Route planning, yearly fee' )
      ( posting = '0000007007' cost_center = '4200' posting_period = '202612' expense_type = 'TRAVEL' amount = '2169.50'
        posting_text = 'Service visit abroad, flight and hotel' )
      ( posting = '0000007008' cost_center = '4300' posting_period = '202611' expense_type = 'TRAVEL' amount = '700.00'
        posting_text = 'Developer conference, train and hotel' ) ).
  ENDMETHOD.
ENDCLASS.
