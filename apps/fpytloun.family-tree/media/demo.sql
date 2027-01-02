INSERT INTO person VALUES
  ('_rowan', 'I0001', 1796745600, 'X'), ('_iris', 'I0002', 1796745600, 'F'),
  ('_jules', 'I0003', 1796745600, 'M'), ('_lina', 'I0004', 1796745600, 'F'),
  ('_ellis', 'I0005', 1796745600, 'M'), ('_sage', 'I0006', 1796745600, 'X');
INSERT INTO person_name (person, ord, type, first, surname) VALUES
  ('_rowan', 0, 'Birth Name', 'Rowan', 'Vale'), ('_iris', 0, 'Birth Name', 'Iris', 'Reed'),
  ('_jules', 0, 'Birth Name', 'Jules', 'Vale'), ('_lina', 0, 'Birth Name', 'Lina', 'Moss'),
  ('_ellis', 0, 'Birth Name', 'Ellis', 'Vale'), ('_sage', 0, 'Birth Name', 'Sage', 'Vale');
INSERT INTO family VALUES
  ('_f1', 'F0001', 1796745600, 'Married', '_jules', '_iris'),
  ('_f2', 'F0002', 1796745600, 'Married', '_ellis', '_lina');
INSERT INTO child_ref VALUES
  ('_f1', 0, '_rowan', NULL, NULL), ('_f1', 1, '_sage', NULL, NULL),
  ('_f2', 0, '_jules', NULL, NULL);
INSERT INTO child_of VALUES ('_rowan', 0, '_f1'), ('_sage', 0, '_f1'), ('_jules', 0, '_f2');
INSERT INTO parent_in VALUES
  ('_jules', 0, '_f1'), ('_iris', 0, '_f1'), ('_ellis', 0, '_f2'), ('_lina', 0, '_f2');
INSERT INTO reader VALUES ('screenshots@example.com', 'I0001');
INSERT INTO place VALUES
  ('_fern', 'P0001', 1796745600, 'Town', 'Fern Hollow', 'Fern Hollow'),
  ('_moss', 'P0002', 1796745600, 'Town', 'Mossbridge', 'Mossbridge');
INSERT INTO event (handle, gramps_id, change, type, place, date_kind, date_val) VALUES
  ('_e1', 'E0001', 1796745600, 'Birth', '_fern', 'val', '1993-12-18'),
  ('_e2', 'E0002', 1796745600, 'Birth', '_moss', 'val', '1965-12-14'),
  ('_e3', 'E0003', 1796745600, 'Marriage', '_fern', 'val', '1991-12-22');
INSERT INTO event_ref VALUES
  ('_rowan', 0, '_e1', 'Primary'), ('_iris', 0, '_e2', 'Primary'), ('_f1', 0, '_e3', 'Family');
INSERT INTO place VALUES ('_birch', 'P0003', 1796745600, 'Town', 'Birch Ford', 'Birch Ford');
INSERT INTO place_coord VALUES ('_fern', '49.2102', '16.1450'), ('_moss', '49.7521', '15.4410');
INSERT INTO event (handle, gramps_id, change, type, place, date_kind, date_val) VALUES
  ('_e4', 'E0004', 1796745600, 'Baptism', '_birch', 'val', '1995-02-10');
INSERT INTO event_ref VALUES ('_sage', 1, '_e4', 'Primary');
INSERT INTO event (handle, gramps_id, change, type, place, date_kind, date_val) VALUES
  ('_e5', 'E0005', 1796745600, 'Birth', '_fern', 'val', '1962-05-04'),
  ('_e6', 'E0006', 1796745600, 'Birth', '_moss', 'val', '1934-08-21'),
  ('_e7', 'E0007', 1796745600, 'Death', '_fern', 'val', '2018-03-16'),
  ('_e8', 'E0008', 1796745600, 'Birth', '_birch', 'val', '1937-11-09'),
  ('_e9', 'E0009', 1796745600, 'Death', '_fern', 'val', '2022-07-12'),
  ('_e10', 'E0010', 1796745600, 'Birth', '_fern', 'val', '1995-01-28');
INSERT INTO event_ref VALUES
  ('_jules', 0, '_e5', 'Primary'), ('_ellis', 0, '_e6', 'Primary'),
  ('_ellis', 1, '_e7', 'Primary'), ('_lina', 0, '_e8', 'Primary'),
  ('_lina', 1, '_e9', 'Primary'), ('_sage', 0, '_e10', 'Primary');

-- Older generations (all invented): eight great-grandparent lines, two Fenn sisters whose
-- parents are therefore on two lines, and three children lost in one winter.
INSERT INTO person VALUES
  ('_owen', 'I0007', 1796745600, 'M'), ('_hazel', 'I0008', 1796745600, 'F'),
  ('_arthur', 'I0009', 1796745600, 'M'), ('_mabel', 'I0010', 1796745600, 'F'),
  ('_victor', 'I0011', 1796745600, 'M'), ('_clara', 'I0012', 1796745600, 'F'),
  ('_silas', 'I0013', 1796745600, 'M'), ('_ada', 'I0014', 1796745600, 'F'),
  ('_felix', 'I0015', 1796745600, 'M'), ('_june', 'I0016', 1796745600, 'F'),
  ('_thomas', 'I0017', 1796745600, 'M'), ('_edith', 'I0018', 1796745600, 'F'),
  ('_george', 'I0019', 1796745600, 'M'), ('_rose', 'I0020', 1796745600, 'F'),
  ('_henry', 'I0021', 1796745600, 'M'), ('_lottie', 'I0022', 1796745600, 'F'),
  ('_elsie', 'I0023', 1796745600, 'F'), ('_harold', 'I0024', 1796745600, 'M'),
  ('_percy', 'I0025', 1796745600, 'M');
INSERT INTO person_name (person, ord, type, first, surname) VALUES
  ('_owen', 0, 'Birth Name', 'Owen', 'Reed'), ('_hazel', 0, 'Birth Name', 'Hazel', 'Birch'),
  ('_arthur', 0, 'Birth Name', 'Arthur', 'Vale'), ('_mabel', 0, 'Birth Name', 'Mabel', 'Fenn'),
  ('_victor', 0, 'Birth Name', 'Victor', 'Moss'), ('_clara', 0, 'Birth Name', 'Clara', 'Thorne'),
  ('_silas', 0, 'Birth Name', 'Silas', 'Reed'), ('_ada', 0, 'Birth Name', 'Ada', 'Wren'),
  ('_felix', 0, 'Birth Name', 'Felix', 'Birch'), ('_june', 0, 'Birth Name', 'June', 'Larkin'),
  ('_thomas', 0, 'Birth Name', 'Thomas', 'Vale'), ('_edith', 0, 'Birth Name', 'Edith', 'Lark'),
  ('_george', 0, 'Birth Name', 'George', 'Fenn'), ('_rose', 0, 'Birth Name', 'Rose', 'Dale'),
  ('_henry', 0, 'Birth Name', 'Henry', 'Moss'), ('_lottie', 0, 'Birth Name', 'Lottie', 'Fenn'),
  ('_elsie', 0, 'Birth Name', 'Elsie', 'Vale'), ('_harold', 0, 'Birth Name', 'Harold', 'Vale'),
  ('_percy', 0, 'Birth Name', 'Percy', 'Vale');
INSERT INTO family VALUES
  ('_f3', 'F0003', 1796745600, 'Married', '_owen', '_hazel'),
  ('_f4', 'F0004', 1796745600, 'Married', '_arthur', '_mabel'),
  ('_f5', 'F0005', 1796745600, 'Married', '_victor', '_clara'),
  ('_f6', 'F0006', 1796745600, 'Married', '_silas', '_ada'),
  ('_f7', 'F0007', 1796745600, 'Married', '_felix', '_june'),
  ('_f8', 'F0008', 1796745600, 'Married', '_thomas', '_edith'),
  ('_f9', 'F0009', 1796745600, 'Married', '_george', '_rose'),
  ('_f10', 'F0010', 1796745600, 'Married', '_henry', '_lottie');
INSERT INTO child_ref VALUES
  ('_f3', 0, '_iris', NULL, NULL), ('_f4', 0, '_ellis', NULL, NULL), ('_f5', 0, '_lina', NULL, NULL),
  ('_f6', 0, '_owen', NULL, NULL), ('_f7', 0, '_hazel', NULL, NULL), ('_f8', 0, '_arthur', NULL, NULL),
  ('_f8', 1, '_elsie', NULL, NULL), ('_f8', 2, '_harold', NULL, NULL), ('_f8', 3, '_percy', NULL, NULL),
  ('_f9', 0, '_lottie', NULL, NULL), ('_f9', 1, '_mabel', NULL, NULL), ('_f10', 0, '_victor', NULL, NULL);
INSERT INTO child_of SELECT child, 0, family FROM child_ref WHERE child NOT IN (SELECT person FROM child_of);
INSERT INTO parent_in SELECT father, 0, handle FROM family WHERE handle NOT IN ('_f1', '_f2');
INSERT INTO parent_in SELECT mother, 0, handle FROM family WHERE handle NOT IN ('_f1', '_f2');
INSERT INTO place VALUES ('_larch', 'P0004', 1796745600, 'Village', 'Larch End', 'Larch End');
INSERT INTO place_coord VALUES ('_birch', '49.4420', '16.6100'), ('_larch', '49.9021', '14.8803');
INSERT INTO event (handle, gramps_id, change, type, place, date_kind, date_val)
SELECT '_' || id, upper(id), 1796745600, type, place, 'val', day
FROM (VALUES
  ('e11', 'Birth', '_birch', '1938-04-02'), ('e12', 'Death', '_birch', '2019-10-11'),
  ('e13', 'Birth', '_larch', '1941-03-05'), ('e14', 'Birth', '_fern', '1905-02-11'),
  ('e15', 'Death', '_fern', '1979-06-30'), ('e16', 'Birth', '_fern', '1908-08-19'),
  ('e17', 'Death', '_moss', '1999-12-01'), ('e18', 'Birth', '_moss', '1901-05-23'),
  ('e19', 'Death', '_moss', '1968-01-14'), ('e20', 'Birth', '_larch', '1910-10-03'),
  ('e21', 'Death', '_moss', '1992-07-27'), ('e22', 'Birth', '_birch', '1908-01-30'),
  ('e23', 'Death', '_birch', '1981-02-09'), ('e24', 'Birth', '_larch', '1912-06-15'),
  ('e25', 'Death', '_birch', '2003-09-08'), ('e26', 'Birth', '_larch', '1915-11-21'),
  ('e27', 'Death', '_larch', '1990-03-17'), ('e28', 'Birth', '_larch', '1918-07-04'),
  ('e29', 'Death', '_larch', '2001-05-22'), ('e30', 'Birth', '_fern', '1872-03-14'),
  ('e31', 'Death', '_fern', '1938-11-02'), ('e32', 'Birth', '_fern', '1875-09-09'),
  ('e33', 'Death', '_fern', '1961-04-25'), ('e34', 'Birth', '_fern', '1870-12-27'),
  ('e35', 'Death', '_fern', '1935-08-03'), ('e36', 'Birth', '_birch', '1873-05-18'),
  ('e37', 'Death', '_fern', '1960-02-12'), ('e38', 'Birth', '_moss', '1862-07-07'),
  ('e39', 'Death', '_moss', '1930-10-29'), ('e40', 'Birth', '_fern', '1880-01-06'),
  ('e41', 'Death', '_moss', '1955-06-18'), ('e42', 'Birth', '_fern', '1909-04-12'),
  ('e43', 'Death', '_fern', '1918-11-20'), ('e44', 'Birth', '_fern', '1912-07-01'),
  ('e45', 'Death', '_fern', '1918-11-27'), ('e46', 'Birth', '_fern', '1915-02-23'),
  ('e47', 'Death', '_fern', '1918-12-04'), ('e48', 'Marriage', '_fern', '1904-09-17'),
  ('e49', 'Marriage', '_fern', '1897-05-08'), ('e50', 'Marriage', '_moss', '1900-02-20')
) v(id, type, place, day);
INSERT INTO event_ref
SELECT person, ord, event, 'Primary' FROM (VALUES
  ('_owen', 0, '_e11'), ('_owen', 1, '_e12'), ('_hazel', 0, '_e13'), ('_arthur', 0, '_e14'),
  ('_arthur', 1, '_e15'), ('_mabel', 0, '_e16'), ('_mabel', 1, '_e17'), ('_victor', 0, '_e18'),
  ('_victor', 1, '_e19'), ('_clara', 0, '_e20'), ('_clara', 1, '_e21'), ('_silas', 0, '_e22'),
  ('_silas', 1, '_e23'), ('_ada', 0, '_e24'), ('_ada', 1, '_e25'), ('_felix', 0, '_e26'),
  ('_felix', 1, '_e27'), ('_june', 0, '_e28'), ('_june', 1, '_e29'), ('_thomas', 0, '_e30'),
  ('_thomas', 1, '_e31'), ('_edith', 0, '_e32'), ('_edith', 1, '_e33'), ('_george', 0, '_e34'),
  ('_george', 1, '_e35'), ('_rose', 0, '_e36'), ('_rose', 1, '_e37'), ('_henry', 0, '_e38'),
  ('_henry', 1, '_e39'), ('_lottie', 0, '_e40'), ('_lottie', 1, '_e41'), ('_elsie', 0, '_e42'),
  ('_elsie', 1, '_e43'), ('_harold', 0, '_e44'), ('_harold', 1, '_e45'), ('_percy', 0, '_e46'),
  ('_percy', 1, '_e47')
) v(person, ord, event);
INSERT INTO event_ref VALUES ('_f8', 0, '_e48', 'Family'), ('_f9', 0, '_e49', 'Family'),
  ('_f10', 0, '_e50', 'Family');

-- Sources, transcribed records and their crop image.
INSERT INTO source (handle, gramps_id, change, title) VALUES
  ('_s1', 'S0001', 1796745600, 'Fern Hollow parish register (demo)'),
  ('_s2', 'S0002', 1796745600, 'Mossbridge civil register (demo)');
INSERT INTO citation (handle, gramps_id, change, page, confidence, source) VALUES
  ('_c1', 'C0001', 1796745600, 'Births 1901-1910, folio 12', '4', '_s1'),
  ('_c2', 'C0002', 1796745600, NULL, '3', '_s1'),
  ('_c3', 'C0003', 1796745600, 'Births 1908, entry 31', '2', '_s2');
INSERT INTO citation_ref VALUES ('_e14', 0, '_c1'), ('_e48', 0, '_c2'), ('_e16', 0, '_c3');
INSERT INTO media (handle, gramps_id, change, src, mime, description, filename) VALUES
  ('_m1', 'O0001', 1796745600, 'record-arthur-vale.png', 'image/png', 'Birth entry of Arthur Vale',
   'record-arthur-vale.png');
INSERT INTO transcription VALUES
  ('_t1', 'T0001', 1796745600, '_c1',
   'Feb. 11. Arthur, son of Thomas Vale, miller, of Fern Hollow no. 4, and Edith, born Lark.', 'en',
   NULL, NULL, '7', '31', '12', NULL, 'agreed', 'Rowan Vale', 'Archive volunteer (demo)', '_m1', NULL, false),
  ('_t2', 'T0002', 1796745600, '_c2',
   'Die 17. Septembris matrimonium contraxerunt Thomas Vale, molitor, et Editha Lark.', 'la',
   'On 17 September Thomas Vale, miller, and Edith Lark married.', 'en', '3', '88', '41', NULL, 'second',
   'Rowan Vale', 'Sage Vale', NULL, 'The second witness is hard to read.', false),
  ('_t3', 'T0003', 1796745600, '_c3', 'Mabel Fenn, daughter of George Fenn and Rose, 19 August.', 'en',
   NULL, NULL, NULL, '12', NULL, NULL, 'first', 'Rowan Vale', NULL, NULL, NULL, false);
INSERT INTO transcription_region VALUES
  ('_t1', 0, 0.06, 0.32, 0.88, 0.12), ('_t1', 1, 0.06, 0.45, 0.42, 0.08),
  ('_t2', 0, 0.1, 0.2, 0.8, 0.18);

-- How sure the links are; a link without a row has not been assessed.
INSERT INTO claim VALUES
  ('parent', '_f4', '_ellis', 'documented', NULL),
  ('event', '_f8', '_e48', 'documented', NULL),
  ('parent', '_f9', '_mabel', 'probable', 'Two men called George Fenn lived in Fern Hollow; only this one had a wife Rose.'),
  ('parent', '_f7', '_hazel', 'family', NULL),
  ('event', '_henry', '_e38', 'other_tree', NULL),
  ('partner', '_f10', NULL, 'unknown', NULL);
INSERT INTO person_privacy VALUES ('_hazel', true);
INSERT INTO note (handle, gramps_id, change, type, text) VALUES
  ('_n1', 'N0001', 1796745600, 'General', 'Arthur kept the mill books in green ink.'),
  ('_n2', 'N0002', 1796745600, 'Research', 'Read the 1872 baptism of Thomas again.');
INSERT INTO note_ref VALUES ('_arthur', 0, '_n1'), ('_thomas', 0, '_n2');
INSERT INTO note_visibility VALUES ('_n1', true);

-- The text of each great-grandparent line.
INSERT INTO family_line VALUES
  ('_arthur', 'The Vales of the mill', 'Millers in Fern Hollow for three generations.', 1796745600),
  ('_mabel', 'The Fenns', 'Smallholders beside the ford; two sisters married into our family.', 1796745600),
  ('_victor', 'The Mosses', 'Carpenters who built half of Mossbridge.', 1796745600),
  ('_clara', 'The Thornes', 'Came from Larch End with a loom and two daughters.', 1796745600),
  ('_silas', 'The Reeds', 'Basket makers of Birch Ford.', 1796745600),
  ('_ada', 'The Wrens', 'Teachers and choir singers.', 1796745600),
  ('_felix', 'The Birches', 'Foresters on the Larch End estate.', 1796745600),
  ('_june', 'The Larkins', 'Kept the post office and everyone''s news.', 1796745600);

-- The family story and interesting facts.
INSERT INTO story VALUES
  ('_y1', 'Y0001', 1796745600, 'story', 'The mill at Fern Hollow',
   'In the autumn of 1904 **Thomas Vale** married Edith Lark and took over the mill below the church. The wheel was old, the debts were older, and the first son arrived before spring.

The winter of 1918 took three of their children within a fortnight. Edith planted three pear trees by the race; two of them still fruit.

Arthur, the eldest, kept the mill until 1960 and wrote every sack of flour into a ledger in green ink.',
   0, true, true),
  ('_y2', 'Y0002', 1796745600, 'fact', 'A spring baby', 'Arthur Vale was born five months after his parents'' wedding.', 0, false, true),
  ('_y3', 'Y0003', 1796745600, 'fact', 'The winter of 1918', 'Elsie, Harold and Percy Vale died within two weeks.', 1, false, true),
  ('_y4', 'Y0004', 1796745600, 'fact', 'One couple, two lines', 'George and Rose Fenn are our ancestors twice over, through two of their daughters.', 2, false, true),
  ('_y5', 'Y0005', 1796745600, 'fact', 'Ninety-one winters', 'Mabel Fenn was born in Fern Hollow and lived to see her ninety-first year.', 3, false, true),
  ('_y6', 'Y0006', 1796745600, 'fact', 'A village with two names', 'Before 1920 the registers call Mossbridge Moosbruck.', 4, false, true),
  ('_y7', 'Y0007', 1796745600, 'fact', 'Older husband', 'Henry Moss was almost eighteen years older than Lottie Fenn.', 5, false, true);
INSERT INTO story_person VALUES
  ('_y1', 0, '_thomas'), ('_y1', 1, '_edith'), ('_y1', 2, '_arthur'),
  ('_y2', 0, '_arthur'), ('_y3', 0, '_elsie'), ('_y3', 1, '_harold'), ('_y3', 2, '_percy'),
  ('_y4', 0, '_george'), ('_y4', 1, '_rose'), ('_y5', 0, '_mabel'), ('_y6', 0, '_henry'),
  ('_y7', 0, '_henry'), ('_y7', 1, '_lottie');

-- Open questions, a hypothesis and the research diary.
INSERT INTO research_question VALUES
  ('_q1', 'Q0001', 1796745600, 'question', '2', 1, '_henry', 'Who were the parents of Henry Moss?',
   'Born 7 July 1862 according to a tree shared by a relative.', 'Search the Mossbridge baptisms 1860-1865.',
   'in_progress', NULL, true, '2026-11-20 18:00:00'),
  ('_q2', 'Q0002', 1796745600, 'hypothesis', '1', 2, '_rose', 'Rose Dale was born in Birch Ford, not in Fern Hollow.',
   'Her marriage entry names Birch Ford.', 'Find her baptism in the Birch Ford register.', 'open', NULL, true,
   '2026-11-02 09:30:00'),
  ('_q3', 'Q0003', 1796745600, 'question', '0', 3, '_thomas', 'When did Thomas Vale take over the mill?',
   NULL, NULL, 'answered', 'In autumn 1904, with his marriage.', true, '2026-10-14 16:45:00');
INSERT INTO research_log VALUES
  ('_l1', 'L0001', 1796745600, '2026-11-20 18:00:00', '_q1', '_henry', 'District archive (demo)',
   'Mossbridge baptisms, book 5', 'Moss 1860-1865', 'not_found', 'No Henry Moss among the baptisms.', NULL,
   '1', '120', 'Jan 1860', 'Dec 1865', '1860', '1865', 'M', true),
  ('_l2', 'L0002', 1796745600, '2026-11-02 09:30:00', '_q2', '_rose', 'District archive (demo)',
   'Birch Ford baptisms, book 2', 'Dale 1873', 'unreadable', 'Water damage on the pages of May 1873.', 'low',
   '44', '47', NULL, NULL, '1873', '1873', 'D', true),
  ('_l3', 'L0003', 1796745600, '2026-10-14 16:45:00', '_q3', '_thomas', 'Family papers',
   'Mill ledger', 'first entry', 'found', 'The first entry in his hand is dated 1 October 1904.', 'high',
   NULL, NULL, '1 October 1904', NULL, '1904-10-01', NULL, NULL, true),
  ('_l4', 'L0004', 1796745600, '2026-09-30 20:10:00', NULL, '_george', 'District archive (demo)',
   'Fern Hollow baptisms, index', 'Fenn 1870', 'partial', 'Two George Fenns, born 1868 and 1870.', 'medium',
   NULL, NULL, NULL, NULL, '1865', '1875', 'F', true);

-- What places were called, and which parish and archive hold their books.
INSERT INTO place_period VALUES
  ('_moss', 0, 1750, 1919, 'Moosbruck', 'Moosbruck', NULL, 'District archive (demo)', NULL),
  ('_moss', 1, 1920, NULL, 'Mossbridge', 'Mossbridge', NULL, 'District archive (demo)', NULL),
  ('_fern', 0, 1700, NULL, 'Fern Hollow', 'Mossbridge', '_moss', 'District archive (demo)', 'No church of its own.');

-- How the places read in a sentence, and the (invented) country each lies in today.
INSERT INTO place_detail VALUES
  ('_fern', 'in Fern Hollow', 'Examplia'), ('_moss', 'in Mossbridge', 'Examplia'),
  ('_birch', 'at Birch Ford', 'Examplia'), ('_larch', 'in Larch End', 'Northmark');
