.. _devguide:

Developer Guide
===============

.. contents::
    :local:
    :depth: 1

.. warning:: To create new processes, refer to the examples found in Emu_.

.. _Emu: https://github.com/bird-house/emu

Building the docs
-----------------

First install an environment with conda/mamba and finch within it.

.. code-block:: console

   $ mamba env create -f environment.yml
   $ mamba activate finch
   $ pip install -e .

Run the Sphinx docs generator:

.. code-block:: console

   $ make docs

.. _testing:

Running tests
-------------

Run tests using pytest_.

First install an environment with conda/mamba and finch within it.

.. code-block:: console

   $ mamba env create -f environment.yml
   $ mamba activate finch
   $ pip install -e .

Run quick tests (skip slow and online):

.. code-block:: console

   $ pytest -m 'not slow and not online'"

Run all tests:

.. code-block:: console

   $ pytest

Check code formatting compliance:

.. code-block:: console

   $ prek run --all-files

.. _pytest: https://docs.pytest.org/en/latest/

Run tests the lazy way
----------------------

Do the same as above using the ``Makefile``.

.. code-block:: console

   $ make test
   $ make test-all
   $ make lint

or, alternatively:

.. code-block:: console

    $ tox

Updating the Conda environment
------------------------------

To update the `conda` specification file for building identical environments_ on a specific operating system:

.. note:: You should perform this regularly within your Pull Requests on your target OS and architecture (64-bit Linux).

.. code-block:: console

   $ mamba env create -f environment.yml
   $ mamba activate finch
   $ make clean
   $ pip install -e .
   $ mamba list -n finch --explicit > spec-file.txt

.. _environments: https://conda.io/projects/conda/en/latest/user-guide/tasks/manage-environments.html#building-identical-conda-environments

Preparing Finch releases
------------------------

In order to prepare a new release version of finch, perform the following steps in a new branch:

* Make sure all code changes have been committed and pushed to `main` (including an entry in CHANGELOG.rst).
* Create a new branch and Pull Request (`prepare-release-vX.Y.Z`).
* Update ``CHANGELOG.rst`` with the release notes for the next version.
* Dry run: ``bump-my-version bump major|minor|patch|build --dry-run --verbose``
* Do it for real: ``bump-my-version bump major|minor|patch``
* Prepare release version: ``bump-my-version bump release``
* Push it: ``git push``
* Merge your Pull Request to `main`.
* Tag the last commit on `main`:
    - Run `$ git tag -a v1.2.3 -m "Release v1.2.3"`.
    - Push the tag to GitHub with `$ git push origin v1.2.3`.
* GitHub Workflow automation should then prepare a deployment to Docker Hub and to `TestPyPI`.
* Create a new release on GitHub using the newly tagged commit with the same version number as the tag:
    - The release title should be the same as the tag name.
    - The release description should be the same as the release notes in ``CHANGELOG.rst``.
* Once the version has been published, the next deployment will then be to the official `PyPI`.
