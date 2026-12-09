CEN4802 - Final Project Task Tracker

Author: Katarina Stojanovic


Description

For this final project, the TaskTracker application was built, tested, and packaged with Maven through Jenkins before being containerized with Docker. An automated performance check was added in Jenkins to check response times against a set limit and prevent the image from being published to Docker Hub if the check failed. The published image was deployed to Kubernetes using Terraform, and the application was verified in a web browser. Application logs, Docker Stats, and Java Flight Recorder were used to observe task activity, container resource usage, and JVM behavior.
