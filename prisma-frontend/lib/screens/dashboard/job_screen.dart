import 'package:flutter/material.dart';
import '../../services/job_service.dart';
import 'package:file_picker/file_picker.dart' as file_picker;

class JobScreen extends StatefulWidget {
  const JobScreen({super.key});

  @override
  State<JobScreen> createState() => _JobScreenState();
}

class _JobScreenState extends State<JobScreen> {
  String resumeText = '';
  List<String> jobs = [];

  void _pickResume() async {
    file_picker.FilePickerResult? result =
        await file_picker.FilePicker.pickFiles(
      type: file_picker.FileType.any,
    );
    if (result != null) {
      // In real app, extract text from PDF/Word. Here, just simulate
      setState(() {
        resumeText = "User's resume text...";
      });
      _getJobs();
    }
  }

  void _getJobs() async {
    final suggestedJobs = await JobService().getRecommendedJobs(
      resumeText: resumeText,
    );
    setState(() {
      jobs = suggestedJobs
          .map((job) => '${job.title} - ${job.company}')
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Job Suggestions")),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            ElevatedButton(onPressed: _pickResume, child: Text("Upload Resume")),
            SizedBox(height: 20),
            Expanded(
              child: ListView.builder(
                itemCount: jobs.length,
                itemBuilder: (context, index) {
                  return ListTile(title: Text(jobs[index]));
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}