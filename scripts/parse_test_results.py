#!/usr/bin/env python3
import os
import csv
import xml.etree.ElementTree as ET
from typing import List, Optional
from pydantic import BaseModel, Field


class TestCase(BaseModel):
    name: str = Field(..., alias='name')  # Use alias for XML attribute
    time: float = Field(..., alias='time')
    result: str


class TestSuite(BaseModel):
    testcases: List[TestCase] = Field(..., alias='testcase')


class TestSuites(BaseModel):
    testsuites: List[TestSuite] = Field(..., alias='testsuite')


def parse_test_results():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    results_dir = os.path.join(script_dir, 'commit-test-results')  # Adjusted path
    output_file = os.path.join(script_dir, 'test_results_summary.csv')

    with open(output_file, 'w', newline='') as csvfile:
        csv_writer = csv.writer(csvfile)
        csv_writer.writerow(['Commit', 'Test Type', 'Test Name', 'Result', 'Duration'])

        for commit_dir in os.listdir(results_dir):
            commit_dir_path = os.path.join(results_dir, commit_dir)
            if not os.path.isdir(commit_dir_path):
                continue

            vitest_xml_path = os.path.join(commit_dir_path, 'vitest.xml')
            playwright_xml_path = os.path.join(commit_dir_path, 'playwright.xml')

            process_xml_file(vitest_xml_path, commit_dir, 'vitest', csv_writer)
            process_xml_file(playwright_xml_path, commit_dir, 'playwright', csv_writer)

    print(f'Test results summary written to {output_file}')


def process_xml_file(xml_path: str, commit: str, test_type: str, central_csv_writer: csv.writer):
    if not os.path.exists(xml_path):
        return

    try:
        tree = ET.parse(xml_path)
        root = tree.getroot()

        # Determine output CSV path based on XML path
        csv_output_path = os.path.splitext(xml_path)[0] + '.csv'

        with open(csv_output_path, 'w', newline='') as individual_csvfile:
          csv_writer = csv.writer(individual_csvfile)
          csv_writer.writerow(['Commit', 'Test Type', 'Test Name', 'Result', 'Duration'])

          # Handle both top-level 'testsuites' and 'testsuite'
          if root.tag == 'testsuites':
              test_suites = root.findall('./testsuite')
          elif root.tag == 'testsuite':
              test_suites = [root]
          else:
              return # Skip if the root tag is unexpected

          for test_suite in test_suites:
            for test_case in test_suite.findall('./testcase'):
              name = test_case.get('name')
              time = float(test_case.get('time'))

              failures = len(test_case.findall('./failure'))
              errors = len(test_case.findall('./error'))
              skipped = len(test_case.findall('./skipped'))

              if failures > 0 or errors > 0:
                  result = 'failed'
              elif skipped > 0:
                  result = 'skipped'
              else:
                  result = 'passed'

              # Write to both central CSV and individual CSV
              central_csv_writer.writerow([commit, test_type, name, result, time])
              csv_writer.writerow([commit, test_type, name, result, time])


    except ET.ParseError as e:
        print(f'Error parsing XML file {xml_path}: {e}')
    except Exception as e:
        print(f'An unexpected error occurred processing {xml_path}: {e}')

if __name__ == '__main__':
    parse_test_results()