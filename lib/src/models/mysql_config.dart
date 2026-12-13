/// The database is configured on the server through its environment; [setup] ignores it.
@Deprecated('The server ignores it, the database is configured through the environment')
class MysqlConfig {
  final String host;
  final int port;
  final String username;
  final String password;
  final String database;

  MysqlConfig({required this.host, required this.port, required this.username, required this.password, required this.database});
}