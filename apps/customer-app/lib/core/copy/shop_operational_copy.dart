/// Shown to customers when [operationalStatus] is `BUSY`.
/// Keep in sync with vendor app `shop_operational_copy.dart`.
const shopBusyCustomerNotice =
    'Due to high demand, your order might take a little longer.';

bool vendorOperationalStatusIsBusy(String? status) =>
    status?.toUpperCase() == 'BUSY';
