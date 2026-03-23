/// SQL queries for reading Space data.
///
/// All queries use PowerSync views which auto-extract JSON fields.
/// All queries filter `deletedAt IS NULL` for soft-delete support.
class Queries {
  /// Returns the current user's ID by finding the user with the most
  /// OWNER memberships (the local user always owns their own decks).
  static const currentUserId = '''
SELECT userId FROM "DeckMember"
WHERE roleId = 'OWNER' AND deletedAt IS NULL
GROUP BY userId
ORDER BY COUNT(*) DESC
LIMIT 1
''';

  static const allDecks = '''
SELECT d.id, d.name, d.description, d.frontLanguage, d.backLanguage,
  d.cardCount, d.createdAt, dm.isActive,
  (SELECT COUNT(*) FROM "Card" c
   WHERE c.deckId = d.id AND c.deletedAt IS NULL) AS actualCardCount,
  (SELECT COUNT(*) FROM "Card" c2
   LEFT JOIN "LearningState" ls ON ls.cardId = c2.id
     AND ls.createdAt = (SELECT MAX(ls2.createdAt) FROM "LearningState" ls2
                         WHERE ls2.cardId = c2.id)
   WHERE c2.deckId = d.id AND c2.deletedAt IS NULL
     AND (ls.nextDueDate IS NULL OR ls.nextDueDate <= ?)) AS dueCount
FROM "Deck" d
JOIN "DeckMember" dm ON dm.deckId = d.id AND dm.deletedAt IS NULL
  AND dm.userId = ?
WHERE d.deletedAt IS NULL
ORDER BY d.name COLLATE NOCASE
''';

  static const cardsForDeck = '''
SELECT c.id, c.front, c.back, c.position, c.deckId, c.groupId,
  c.mirrorCardId, c.createdAt,
  ls.nextDueDate, ls.fsrsStability, ls.fsrsState, ls.streakKnown,
  ls.fsrsDifficulty, ls.fsrsReps, ls.fsrsLapses, ls.fsrsLastReview
FROM "Card" c
LEFT JOIN "LearningState" ls ON ls.cardId = c.id
  AND ls.createdAt = (SELECT MAX(ls2.createdAt) FROM "LearningState" ls2
                      WHERE ls2.cardId = c.id)
WHERE c.deckId = ? AND c.deletedAt IS NULL
ORDER BY c.position ASC
''';

  static const singleCard = '''
SELECT c.id, c.front, c.back, c.position, c.deckId, c.groupId,
  c.mirrorCardId, c.createdAt,
  ls.id AS lsId, ls.userId, ls.cardId AS lsCardId, ls.nextDueDate,
  ls.streakKnown, ls.fsrsStability, ls.fsrsDifficulty, ls.fsrsState,
  ls.fsrsReps, ls.fsrsLapses, ls.fsrsLastReview, ls.createdAt AS lsCreatedAt
FROM "Card" c
LEFT JOIN "LearningState" ls ON ls.cardId = c.id
  AND ls.createdAt = (SELECT MAX(ls2.createdAt) FROM "LearningState" ls2
                      WHERE ls2.cardId = c.id)
WHERE c.id = ? AND c.deletedAt IS NULL
''';

  static const searchCards = '''
SELECT c.id, c.front, c.back, c.position, c.deckId, c.groupId,
  c.mirrorCardId, c.createdAt,
  d.name AS deckName,
  ls.nextDueDate, ls.fsrsStability, ls.fsrsState, ls.streakKnown
FROM "Card" c
JOIN "Deck" d ON d.id = c.deckId AND d.deletedAt IS NULL
LEFT JOIN "LearningState" ls ON ls.cardId = c.id
  AND ls.createdAt = (SELECT MAX(ls2.createdAt) FROM "LearningState" ls2
                      WHERE ls2.cardId = c.id)
WHERE c.deletedAt IS NULL
  AND (c.front LIKE ? OR c.back LIKE ?)
ORDER BY d.name COLLATE NOCASE, c.position ASC
LIMIT 50
''';

  static const deckById = '''
SELECT d.id, d.name, d.description, d.frontLanguage, d.backLanguage,
  d.cardCount, d.createdAt
FROM "Deck" d
WHERE d.id = ? AND d.deletedAt IS NULL
''';

  static const repetitionsForDeck30Days = '''
SELECT r.confidence, r.createdAt
FROM "Repetition" r
JOIN "Card" c ON c.id = r.cardId AND c.deletedAt IS NULL
WHERE c.deckId = ?
  AND r.createdAt >= ?
ORDER BY r.createdAt ASC
''';
}
