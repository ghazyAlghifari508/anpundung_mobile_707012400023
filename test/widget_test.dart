import 'dart:convert';
import 'dart:typed_data';

import 'package:anpundung_mobile_707012400023/config/api_config.dart';
import 'package:anpundung_mobile_707012400023/cubits/kategori_cubit.dart';
import 'package:anpundung_mobile_707012400023/cubits/laporan_cubit.dart';
import 'package:anpundung_mobile_707012400023/main.dart';
import 'package:anpundung_mobile_707012400023/models/upload_file_data.dart';
import 'package:anpundung_mobile_707012400023/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('UploadFileData & ApiConfig helpers', () {
    test('validates allowed extensions and 5MB size limit', () {
      expect(
        UploadFileData.validate(name: 'bukti_pungli.jpg', sizeBytes: 1024),
        isNull,
      );
      expect(
        UploadFileData.validate(name: 'video_kejadian.mp4', sizeBytes: 2048),
        isNull,
      );
      expect(
        UploadFileData.validate(name: 'malware.exe', sizeBytes: 1024),
        contains('tidak didukung'),
      );
      expect(
        UploadFileData.validate(
          name: 'besar.png',
          sizeBytes: 6 * 1024 * 1024,
        ),
        contains('maksimal 5 MB'),
      );
    });

    test('normalizes local media URLs to emulator host', () {
      expect(
        ApiConfig.resolveMediaUrl('http://127.0.0.1/storage/bukti/a.png'),
        'http://10.0.2.2:8000/storage/bukti/a.png',
      );
      expect(
        ApiConfig.resolveMediaUrl(null, 'bukti/b.jpg'),
        'http://10.0.2.2:8000/storage/bukti/b.jpg',
      );
      expect(
        ApiConfig.resolveMediaUrl('https://images.unsplash.com/photo-1.jpg'),
        'https://images.unsplash.com/photo-1.jpg',
      );
    });
  });

  group('ApiService REST & Multipart Upload', () {
    test('login persists token and fetches relational laporans', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/login') {
          return http.Response(
            jsonEncode({
              'status': true,
              'message': 'Login Berhasil',
              'data': {
                'id': 2,
                'nama': 'Ghazy Nabil Alghfari',
                'email': 'ghazy@telkom.ac.id',
                'role': 'user',
                'token': 'token_rahasia_123',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/laporan') {
          expect(
            request.headers['Authorization'],
            'Bearer token_rahasia_123',
          );
          return http.Response(
            jsonEncode({
              'status': true,
              'data': [
                {
                  'kode_laporan': 10,
                  'judul': 'Pungli Parkir Braga',
                  'tanggal': '2026-12-18',
                  'alamat': 'Jl. Braga No. 12, Bandung',
                  'deskripsi': 'Tarif parkir diminta melebihi ketentuan.',
                  'id_kategori': 3,
                  'user_id': 2,
                  'status_tindakan': 'Pending',
                  'kategori': {'id': 3, 'nama_kategori': 'Parkir Liar'},
                  'bukti': [
                    {
                      'kode_bukti': 5,
                      'kode_laporan': 10,
                      'jenis': 'Gambar',
                      'path_file': 'bukti/foto.png',
                      'file_url': 'http://127.0.0.1/storage/bukti/foto.png',
                    },
                  ],
                },
              ],
            }),
            200,
          );
        }
        return http.Response('{"message":"Not found"}', 404);
      });

      final api = ApiService(client: mockClient);
      final user = await api.login(
        email: 'ghazy@telkom.ac.id',
        password: 'password',
      );
      expect(user.name, 'Ghazy Nabil Alghfari');
      expect(await api.getToken(), 'token_rahasia_123');

      final laporans = await api.getLaporans();
      expect(laporans, hasLength(1));
      expect(laporans.first.namaKategori, 'Parkir Liar');
      expect(laporans.first.buktiList, hasLength(1));
      expect(
        laporans.first.buktiList.first.resolvedFileUrl,
        'http://10.0.2.2:8000/storage/bukti/foto.png',
      );
    });

    test('uploadBukti sends MultipartRequest with bearer token', () async {
      SharedPreferences.setMockInitialValues({'auth_token': 'tok_upload'});

      String? capturedAuth;
      String? capturedContentType;
      final mockClient = MockClient((request) async {
        capturedAuth = request.headers['Authorization'];
        capturedContentType = request.headers['content-type'];
        return http.Response(
          jsonEncode({
            'status': true,
            'message': 'Bukti berhasil diupload',
            'data': {
              'kode_bukti': 77,
              'kode_laporan': 10,
              'jenis': 'Gambar',
              'path_file': 'bukti/sample.png',
            },
            'file_url': 'http://127.0.0.1:8000/storage/bukti/sample.png',
          }),
          201,
        );
      });

      final api = ApiService(client: mockClient);
      final bukti = await api.uploadBukti(
        kodeLaporan: 10,
        deskripsi: 'Foto karcis ilegal',
        file: UploadFileData(
          name: 'karcis.png',
          bytes: Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
          sizeBytes: 8,
          extension: 'png',
        ),
      );

      expect(capturedAuth, 'Bearer tok_upload');
      expect(capturedContentType, contains('multipart/form-data'));
      expect(bukti.kodeBukti, 77);
      expect(
        bukti.resolvedFileUrl,
        'http://10.0.2.2:8000/storage/bukti/sample.png',
      );
    });

    test('deleteKategori throws ApiException on 409 conflict', () async {
      SharedPreferences.setMockInitialValues({'auth_token': 'tok_1'});
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': false,
            'message': 'Kategori masih digunakan oleh 4 laporan.',
          }),
          409,
        );
      });

      final api = ApiService(client: mockClient);
      expect(
        () => api.deleteKategori(1),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
        ),
      );
    });
  });

  group('Cubits & Widget UI Integration', () {
    test('KategoriCubit and LaporanCubit emit Loaded states', () async {
      SharedPreferences.setMockInitialValues({'auth_token': 'tok_cubit'});
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/kategori') {
          return http.Response(
            jsonEncode({
              'status': true,
              'data': [
                {'id': 1, 'nama_kategori': 'Pungli', 'laporan_count': 4},
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/api/laporan') {
          return http.Response(
            jsonEncode({
              'status': true,
              'data': [
                {
                  'kode_laporan': 21,
                  'judul': 'Pungli Terminal',
                  'tanggal': '2026-12-18',
                  'alamat': 'Terminal Leuwi Panjang',
                  'deskripsi': 'Pungutan liar penumpang',
                  'id_kategori': 1,
                  'user_id': 2,
                  'status_tindakan': 'Pending',
                  'kategori': {'id': 1, 'nama_kategori': 'Pungli'},
                  'bukti': [],
                },
              ],
            }),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      final api = ApiService(client: mockClient);
      final kategoriCubit = KategoriCubit(api);
      final laporanCubit = LaporanCubit(api);

      await kategoriCubit.loadKategoris();
      await laporanCubit.loadLaporans(idKategori: 1);

      expect(kategoriCubit.state, isA<KategoriLoaded>());
      expect(
        (kategoriCubit.state as KategoriLoaded).kategoris.first.laporanCount,
        4,
      );
      expect(laporanCubit.state, isA<LaporanLoaded>());
      expect(
        (laporanCubit.state as LaporanLoaded).laporans.first.judul,
        'Pungli Terminal',
      );

      await kategoriCubit.close();
      await laporanCubit.close();
    });

    testWidgets('AnpundungApp renders tabs, relational data, and identity', (
      WidgetTester tester,
    ) async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/dashboard') {
          return http.Response(
            jsonEncode({
              'status': true,
              'data': {
                'total_laporan': 30,
                'status_pending': 10,
                'status_proses': 6,
                'status_selesai': 7,
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/kategori') {
          return http.Response(
            jsonEncode({
              'status': true,
              'data': [
                {'id': 1, 'nama_kategori': 'Pungli', 'laporan_count': 4},
                {'id': 2, 'nama_kategori': 'Parkir Liar', 'laporan_count': 6},
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/api/berita') {
          return http.Response(
            jsonEncode({
              'status': true,
              'data': {
                'data': [
                  {
                    'id': 1,
                    'title': 'Satgas Saber Pungli Bandung',
                    'slug': 'satgas-saber-pungli',
                    'excerpt': 'Pengawasan di sektor perizinan.',
                    'content': 'Konten lengkap berita anti pungli Bandung.',
                    'image': null,
                  },
                ],
              },
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'status': true, 'data': {}}), 200);
      });

      await tester.pumpWidget(
        AnpundungApp(apiService: ApiService(client: mockClient)),
      );
      await tester.pumpAndSettle();

      expect(find.text('ANPUNDUNG'), findsOneWidget);
      expect(find.text('30'), findsOneWidget);
      expect(find.text('Satgas Saber Pungli Bandung'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Kategori'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('4 Laporan Terkait'), findsOneWidget);
      expect(find.text('6 Laporan Terkait'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Profil'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Ghazy Nabil Alghfari'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.textContaining('Ghazy Nabil Alghfari'), findsOneWidget);
      expect(find.textContaining('707012400023'), findsOneWidget);
    });
  });
}
