/// Murojaatlar ro'yxatining guruhi. Server ularni `status=active|closed`
/// bilan alohida sahifalaydi (web `useMyChats`: faollari 50 tadan,
/// yakunlanganlari 20 tadan) — eski faol suhbat yakunlanganlar ortida
/// ikkinchi sahifada qolib ketmaydi.
enum SupportTicketGroup {
  active('active', 50),
  closed('closed', 20);

  const SupportTicketGroup(this.status, this.pageSize);

  /// `GET /support/tickets/me?status=` qiymati.
  final String status;

  /// Bir sahifadagi murojaatlar soni.
  final int pageSize;
}
