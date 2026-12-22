#!/bin/bash

docker compose ps && curl -sI -H "Host: localhost:8080" http://localhost:8080/ | grep -iE "HTTP/|location:|strict|content-security|nosniff"