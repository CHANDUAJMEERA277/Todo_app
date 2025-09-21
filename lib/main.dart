import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

void main() {
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _isDarkMode = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chandu To-Do App',
      theme: _isDarkMode ? ThemeData.dark() : ThemeData.light(),
      home: TodoApp(
        isDarkMode: _isDarkMode,
        toggleTheme: () {
          setState(() {
            _isDarkMode = !_isDarkMode;
          });
        },
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

class TodoApp extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback toggleTheme;

  TodoApp({required this.isDarkMode, required this.toggleTheme});

  @override
  _TodoAppState createState() => _TodoAppState();
}

class _TodoAppState extends State<TodoApp> {
  List<Map<String, dynamic>> _tasks = [];
  TextEditingController _controller = TextEditingController();
  TextEditingController _searchController = TextEditingController();
  DateTime? _selectedDateTime;
  String _selectedPriority = 'Medium';
  List<Map<String, dynamic>> _filteredTasks = [];

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  // Save tasks to shared_preferences
  Future<void> _saveTasks() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString('tasks', jsonEncode(_tasks));
  }

  // Load tasks from shared_preferences
  Future<void> _loadTasks() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? tasksString = prefs.getString('tasks');
    if (tasksString != null) {
      setState(() {
        _tasks = List<Map<String, dynamic>>.from(jsonDecode(tasksString));
        _filteredTasks = List.from(_tasks);
      });
    }
  }

  void _addTask(String task) {
    if (task.isEmpty || _selectedDateTime == null) return;
    Map<String, dynamic> newTask = {
      'task': task,
      'done': false,
      'dateTime': _selectedDateTime!.toIso8601String(),
      'priority': _selectedPriority,
    };
    setState(() {
      _tasks.add(newTask);
      _filteredTasks = List.from(_tasks);
    });
    _controller.clear();
    _selectedDateTime = null;
    _selectedPriority = 'Medium';
    _saveTasks();
  }

  void _toggleDone(int index) {
    setState(() {
      _filteredTasks[index]['done'] = !_filteredTasks[index]['done'];
      // Update the main _tasks list too
      int mainIndex = _tasks.indexOf(_filteredTasks[index]);
      _tasks[mainIndex]['done'] = _filteredTasks[index]['done'];
    });
    _saveTasks();
  }

  void _deleteTask(int index) {
    int mainIndex = _tasks.indexOf(_filteredTasks[index]);
    setState(() {
      _tasks.removeAt(mainIndex);
      _filteredTasks.removeAt(index);
    });
    _saveTasks();
  }

  Future<void> _pickDateTime() async {
    DateTime now = DateTime.now();
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now.subtract(Duration(days: 365)),
      lastDate: now.add(Duration(days: 365)),
    );

    if (pickedDate != null) {
      TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (pickedTime != null) {
        setState(() {
          _selectedDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  void _searchTasks(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredTasks = List.from(_tasks);
      } else {
        _filteredTasks = _tasks
            .where(
              (task) =>
                  task['task'].toLowerCase().contains(query.toLowerCase()),
            )
            .toList();
      }
    });
  }

  void _sortTasksByDate() {
    setState(() {
      _filteredTasks.sort(
        (a, b) => DateTime.parse(
          a['dateTime'],
        ).compareTo(DateTime.parse(b['dateTime'])),
      );
    });
  }

  void _sortTasksByPriority() {
    Map<String, int> priorityMap = {'High': 1, 'Medium': 2, 'Low': 3};
    setState(() {
      _filteredTasks.sort(
        (a, b) =>
            priorityMap[a['priority']]!.compareTo(priorityMap[b['priority']]!),
      );
    });
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'High':
        return Colors.red[300]!;
      case 'Medium':
        return Colors.yellow[300]!;
      case 'Low':
        return Colors.green[300]!;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Pro To-Do App'),
        actions: [
          IconButton(
            icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.toggleTheme,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(50),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              onChanged: _searchTasks,
              decoration: InputDecoration(
                hintText: 'Search tasks...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                filled: true,
                fillColor: widget.isDarkMode
                    ? Colors.grey[800]
                    : Colors.grey[200],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      labelText: 'Task name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                DropdownButton<String>(
                  value: _selectedPriority,
                  items: ['High', 'Medium', 'Low']
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedPriority = value!;
                    });
                  },
                ),
                SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _pickDateTime,
                  child: Text(
                    _selectedDateTime == null
                        ? 'Pick Date & Time'
                        : DateFormat(
                            'yyyy-MM-dd HH:mm',
                          ).format(_selectedDateTime!),
                  ),
                ),
                SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _addTask(_controller.text),
                  child: Text('Add'),
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              TextButton.icon(
                onPressed: _sortTasksByDate,
                icon: Icon(Icons.date_range),
                label: Text('Sort by Date'),
              ),
              TextButton.icon(
                onPressed: _sortTasksByPriority,
                icon: Icon(Icons.flag),
                label: Text('Sort by Priority'),
              ),
            ],
          ),
          Expanded(
            child: _filteredTasks.isEmpty
                ? Center(child: Text('No tasks!'))
                : ListView.builder(
                    itemCount: _filteredTasks.length,
                    itemBuilder: (context, index) {
                      var task = _filteredTasks[index];
                      return Dismissible(
                        key: Key(task['task'] + task['dateTime']),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => _deleteTask(index),
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: Icon(Icons.delete, color: Colors.white),
                        ),
                        child: Card(
                          margin: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          color: task['done']
                              ? Colors.grey[400]
                              : _getPriorityColor(task['priority']),
                          child: ListTile(
                            title: Text(
                              task['task'],
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                decoration: task['done']
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                              ),
                            ),
                            subtitle: Text(
                              'Due: ${DateFormat('yyyy-MM-dd – HH:mm').format(DateTime.parse(task['dateTime']))} | Priority: ${task['priority']}',
                            ),
                            leading: Checkbox(
                              value: task['done'],
                              onChanged: (_) => _toggleDone(index),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
