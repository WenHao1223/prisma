"""
conftest.py — Shared pytest fixtures and path setup.
"""
import sys
import os

# Make agent/ importable from tests/
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "agent"))
