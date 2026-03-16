import 'package:appwrite/appwrite.dart';
import 'package:uuid/uuid.dart';

void main() async {
  final client = Client()
    .setEndpoint('https://cloud.appwrite.io/v1')
    .setProject('678e0ea6001d67ad9cd1');
    
  final databases = Databases(client);

  final List<Map<String, dynamic>> booksToAdd = [
    {"book_title": "Introduction to Algorithms", "author": "Thomas H. Cormen", "total_copies": 10, "available_copies": 5},
    {"book_title": "Clean Code", "author": "Robert C. Martin", "total_copies": 8, "available_copies": 8},
    {"book_title": "Design Patterns", "author": "Erich Gamma", "total_copies": 12, "available_copies": 2},
    {"book_title": "Artificial Intelligence: A Modern Approach", "author": "Stuart Russell", "total_copies": 15, "available_copies": 10},
    {"book_title": "Computer Networking", "author": "James F. Kurose", "total_copies": 7, "available_copies": 3},
    {"book_title": "Operating System Concepts", "author": "Abraham Silberschatz", "total_copies": 20, "available_copies": 18},
    {"book_title": "The C Programming Language", "author": "Brian W. Kernighan", "total_copies": 25, "available_copies": 2},
    {"book_title": "Head First Design Patterns", "author": "Eric Freeman", "total_copies": 10, "available_copies": 6},
    {"book_title": "Code Complete", "author": "Steve McConnell", "total_copies": 5, "available_copies": 5},
    {"book_title": "Cracking the Coding Interview", "author": "Gayle Laakmann McDowell", "total_copies": 30, "available_copies": 1},
    {"book_title": "Database System Concepts", "author": "Abraham Silberschatz", "total_copies": 12, "available_copies": 10},
    {"book_title": "Structure and Interpretation of Computer Programs", "author": "Harold Abelson", "total_copies": 4, "available_copies": 4},
    {"book_title": "Compilers: Principles, Techniques, and Tools", "author": "Alfred V. Aho", "total_copies": 6, "available_copies": 3},
    {"book_title": "Modern Operating Systems", "author": "Andrew S. Tanenbaum", "total_copies": 8, "available_copies": 5},
    {"book_title": "The Pragmatic Programmer", "author": "Andrew Hunt", "total_copies": 15, "available_copies": 12},
    {"book_title": "Refactoring", "author": "Martin Fowler", "total_copies": 10, "available_copies": 8},
    {"book_title": "Computer Architecture", "author": "John L. Hennessy", "total_copies": 7, "available_copies": 2},
    {"book_title": "Effective Java", "author": "Joshua Bloch", "total_copies": 14, "available_copies": 14},
    {"book_title": "Learning Python", "author": "Mark Lutz", "total_copies": 20, "available_copies": 15},
    {"book_title": "Automate the Boring Stuff with Python", "author": "Al Sweigart", "total_copies": 18, "available_copies": 10},
    {"book_title": "JavaScript: The Good Parts", "author": "Douglas Crockford", "total_copies": 11, "available_copies": 4},
    {"book_title": "Eloquent JavaScript", "author": "Marijn Haverbeke", "total_copies": 9, "available_copies": 9},
    {"book_title": "You Don't Know JS", "author": "Kyle Simpson", "total_copies": 5, "available_copies": 1},
    {"book_title": "Designing Data-Intensive Applications", "author": "Martin Kleppmann", "total_copies": 12, "available_copies": 7},
    {"book_title": "Grokking Algorithms", "author": "Aditya Bhargava", "total_copies": 16, "available_copies": 5},
    {"book_title": "Deep Learning", "author": "Ian Goodfellow", "total_copies": 8, "available_copies": 8},
    {"book_title": "Pattern Recognition and Machine Learning", "author": "Christopher M. Bishop", "total_copies": 6, "available_copies": 3},
    {"book_title": "Hands-On Machine Learning", "author": "Aurélien Géron", "total_copies": 14, "available_copies": 4},
    {"book_title": "Speech and Language Processing", "author": "Daniel Jurafsky", "total_copies": 5, "available_copies": 5},
    {"book_title": "Computer Vision: Algorithms and Applications", "author": "Richard Szeliski", "total_copies": 7, "available_copies": 2},
    {"book_title": "Introduction to Automata Theory", "author": "John E. Hopcroft", "total_copies": 9, "available_copies": 8},
    {"book_title": "Discrete Mathematics and Its Applications", "author": "Kenneth H. Rosen", "total_copies": 15, "available_copies": 11},
    {"book_title": "The Mythical Man-Month", "author": "Frederick P. Brooks Jr.", "total_copies": 8, "available_copies": 6},
    {"book_title": "The Art of Computer Programming", "author": "Donald E. Knuth", "total_copies": 4, "available_copies": 4},
    {"book_title": "Algorithms", "author": "Robert Sedgewick", "total_copies": 12, "available_copies": 9},
    {"book_title": "TCP/IP Illustrated", "author": "W. Richard Stevens", "total_copies": 5, "available_copies": 2},
    {"book_title": "Distributed Systems", "author": "Maarten van Steen", "total_copies": 10, "available_copies": 7},
    {"book_title": "Cryptography and Network Security", "author": "William Stallings", "total_copies": 18, "available_copies": 15},
    {"book_title": "Software Engineering", "author": "Ian Sommerville", "total_copies": 11, "available_copies": 8},
    {"book_title": "Information Retrieval", "author": "Christopher D. Manning", "total_copies": 6, "available_copies": 6},
    {"book_title": "Introduction to Machine Learning", "author": "Ethem Alpaydin", "total_copies": 9, "available_copies": 3},
    {"book_title": "Cybersecurity and Cyberwar", "author": "P.W. Singer", "total_copies": 7, "available_copies": 4},
    {"book_title": "The Linux Command Line", "author": "William E. Shotts", "total_copies": 22, "available_copies": 20},
    {"book_title": "Advanced Programming in the UNIX Environment", "author": "W. Richard Stevens", "total_copies": 5, "available_copies": 2},
    {"book_title": "Thinking in Java", "author": "Bruce Eckel", "total_copies": 8, "available_copies": 5},
    {"book_title": "Head First Java", "author": "Kathy Sierra", "total_copies": 15, "available_copies": 10},
    {"book_title": "Spring in Action", "author": "Craig Walls", "total_copies": 10, "available_copies": 7},
    {"book_title": "Pro Git", "author": "Scott Chacon", "total_copies": 12, "available_copies": 11},
    {"book_title": "Domain-Driven Design", "author": "Eric Evans", "total_copies": 6, "available_copies": 2},
    {"book_title": "Building Microservices", "author": "Sam Newman", "total_copies": 14, "available_copies": 8}
  ];

  print('Starting to seed books...');
  for (final book in booksToAdd) {
    try {
      await databases.createDocument(
        databaseId: '678e0ebd00037fcacec6', // default database
        collectionId: 'library_books',
        documentId: ID.unique(),
        data: book,
      );
      print('Added: ${book["book_title"]}');
    } catch (e) {
      print('Failed to add ${book["book_title"]}: $e');
    }
  }
  print('Done seeding!');
}
